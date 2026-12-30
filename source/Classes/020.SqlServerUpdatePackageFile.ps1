<#
    .SYNOPSIS
        Maintain one approved SQL Server update file.

    .DESCRIPTION
        Keep a verified Microsoft executable in a folder for use by one or
        more instances. You can run this resource on a distribution server.
        It does not install updates or require a SQL Server instance.

        ## Requirements

        - Use a Windows target node. Create the destination directory first.
        - Grant the execution account read access to inspect the file. To publish
          a replacement, grant permission to create files and subdirectories,
          rename files and remove files in the destination directory.
        - To download by KB, allow access to the Microsoft builds workbook,
          Update Catalog and download locations. For an explicit URL, allow access
          to that location. The node must trust the Microsoft signing certificate.

        ## Maintain the repository

        Use a separate destination for each approved release. An invalid or
        different file is replaced only after the download passes verification.
        A missing Microsoft checksum causes a warning. A signature failure or
        checksum mismatch prevents publication. Set **_exist** to `$false` to remove a verified
        package. This leaves adjacent files and installed updates unchanged.

        ## Export the files

        Use `dsc resource export` with a **Path** filter for one directory.
        For example, supply `{"Path":"C:/Approved"}`. Without it, the resource
        warns and returns no entries. Supply any required share credentials
        again before you apply the export.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlServerUpdatePackageFile).

    .PARAMETER DestinationPath
        Specify the full local or UNC path of one `.exe` file. Create the parent folder
        before you apply the configuration.

    .PARAMETER _exist
        Set this property to `$true` or omit it to keep the approved file. Specify
        **KB** or **Url**. Set it to `$false` to remove only the verified file.

    .PARAMETER KB
        Specify the Microsoft KB number, for example `KB5042211`. To keep the file, specify
        either **KB** or **Url**.

    .PARAMETER Url
        Specify an HTTPS URL. Keep the original SQL Server file name with its
        KB number in the URL or in **DestinationPath**. To keep the file, specify either **Url** or **KB**.

    .PARAMETER SourceCredential
        Supply a credential to access the network share. Omit it to use the execution
        account.

    .PARAMETER Path
        Use this directory only as an export filter. Omit it during enforcement.

    .PARAMETER Reasons
        Read why the existing file does not meet the desired state. The reasons
        can include a missing file, a verification failure, or a different KB.

    .EXAMPLE
        SqlServerUpdatePackageFile SecurityUpdate
        {
            DestinationPath = 'C:\Approved\SQLServer2022-KB5042211-x64.exe'
            KB              = 'KB5042211'
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlServerUpdatePackageFile : ResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $DestinationPath

    # Microsoft DSC requires a Boolean. Omission requests presence.
    [DscProperty()]
    [System.Boolean]
    $_exist = $true

    [DscProperty()]
    [ValidatePattern('^(?:KB)?\d{6,8}$')]
    [System.String]
    $KB

    [DscProperty()]
    [System.String]
    $Url

    [DscProperty()]
    [PSCredential]
    $SourceCredential

    [DscProperty()]
    [System.String]
    $Path

    [DscProperty(NotConfigurable)]
    [SqlReason[]]
    $Reasons

    hidden [System.Boolean] $MissingDirectory

    SqlServerUpdatePackageFile () : base ($PSScriptRoot)
    {
        $this.ExcludeDscProperties += @('DestinationPath', 'Url', 'SourceCredential', 'Path')
    }

    [SqlServerUpdatePackageFile] Get()
    {
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        return ([ResourceBase] $this).Test()
    }

    # The PowerShell adapter checks for this method on the concrete class.
    hidden [void] SetHandlesExist()
    {
        return
    }

    [void] Set()
    {
        ([ResourceBase] $this).Set()
    }

    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        # Windows PowerShell lacks Path.IsPathFullyQualified. Reject a
        # drive-relative path even though IsPathRooted accepts it.
        $absolute = $this.DestinationPath -match '^(?:[A-Za-z]:[\\/]|\\\\[^\\/]+[\\/][^\\/]+[\\/])'
        if ([System.IO.Path]::DirectorySeparatorChar -eq '/')
        {
            $absolute = $this.DestinationPath -match '^/'
        }

        if ($this.Path -or -not $absolute -or
            [System.IO.Path]::GetExtension($this.DestinationPath) -ne '.exe')
        {
            New-ArgumentException -ArgumentName 'DestinationPath' -Message $this.localizedData.InvalidDestination
        }

        if (-not $this._exist)
        {
            $properties.Remove('KB')
            return
        }

        # Compare the verified KB observed at the destination with the approved KB.
        # Without a source, Get can still inspect the file, but Set cannot publish it.
        $properties.KB = [System.String]::Empty
        if ($this.Url)
        {
            $requestedKb = $null
            try
            {
                $requestedKb = Get-SqlServerUpdateKbFromUrl -Url $this.Url -DestinationPath $this.DestinationPath -ErrorAction 'Stop'
            }
            catch
            {
                New-ArgumentException -ArgumentName 'Url' -Message $this.localizedData.InvalidSource
            }

            if ($this.KB -or -not $requestedKb)
            {
                New-ArgumentException -ArgumentName 'Url' -Message $this.localizedData.InvalidSource
            }

            $properties.KB = $requestedKb
        }
        elseif ($this.KB)
        {
            $properties.KB = 'KB' + ($this.KB -replace '^KB', '')
        }
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $state = @{
            _exist = $false
        }

        try
        {
            $lookup = @{
                Path             = $properties.DestinationPath
                SourceCredential = $this.SourceCredential
                Force            = $true
                ErrorAction      = 'Stop'
            }

            $destination = Use-SqlServerUpdateFilePath @lookup -Operation {
                param
                (
                    [Parameter(Mandatory = $true)]
                    [System.String]
                    $NativePath
                )

                try
                {
                    $null = Get-Item -LiteralPath $NativePath -ErrorAction 'Stop'
                    return @{
                        Exists           = $true
                        MissingDirectory = $false
                    }
                }
                catch [System.Management.Automation.ItemNotFoundException]
                {
                    # Check the directory while the share credential is still active.
                    $parentPath = [System.IO.Path]::GetDirectoryName($NativePath)
                    return @{
                        Exists           = $false
                        MissingDirectory = -not (Test-Path -LiteralPath $parentPath -PathType 'Container' -ErrorAction 'Stop')
                    }
                }
            }

            $this.MissingDirectory = $destination.MissingDirectory
            if ($destination.Exists)
            {
                $state._exist = $true
                $inspect = @{
                    FilePath         = $properties.DestinationPath
                    SourceCredential = $this.SourceCredential
                    ErrorAction      = 'Stop'
                }

                if (Test-SqlDscServerUpdatePackage @inspect)
                {
                    $metadata = Get-SqlDscServerUpdatePackage @inspect
                    $state.KB = $metadata.KB

                    if ($this._exist -and -not ($this.KB -or $this.Url))
                    {
                        $state.Reasons = @(
                            @{
                                Code   = 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:SourceRequired'
                                Phrase = $this.localizedData.InvalidSource
                            }
                        )
                    }
                }
                elseif ($this._exist)
                {
                    $state.Reasons = @(
                        @{
                            Code   = 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:PackageVerificationFailed'
                            Phrase = $this.localizedData.PackageVerificationFailed -f $this.DestinationPath
                        }
                    )
                }
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ReadFailed -f $this.DestinationPath) -ErrorRecord $_
        }

        return $state
    }

    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        $parameters = @{
            SourceCredential = $this.SourceCredential
            Force            = $true
            ErrorAction      = 'Stop'
        }

        if ($this._exist)
        {
            if ($this.MissingDirectory)
            {
                New-ObjectNotFoundException -Message ($this.localizedData.MissingDirectory -f $this.DestinationPath)
            }

            if ($this.KB)
            {
                $parameters.KB = $this.KB
            }
            elseif ($this.Url)
            {
                $parameters.Url = $this.Url
            }
            else
            {
                New-ArgumentException -ArgumentName 'KB' -Message $this.localizedData.InvalidSource
            }
        }

        try
        {
            if (-not $this._exist)
            {
                Remove-SqlDscServerUpdatePackageFile -FilePath $this.DestinationPath @parameters
            }
            else
            {
                $null = Save-SqlDscServerUpdatePackage -DestinationPath $this.DestinationPath @parameters
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.DestinationPath) -ErrorRecord $_
        }
    }

    static [SqlServerUpdatePackageFile[]] Export()
    {
        return [SqlServerUpdatePackageFile]::new().ExportInstances($null)
    }

    static [SqlServerUpdatePackageFile[]] Export([SqlServerUpdatePackageFile] $filteringInstance)
    {
        return [SqlServerUpdatePackageFile]::new().ExportInstances($filteringInstance)
    }

    hidden [ResourceBase[]] ExportInstances([ResourceBase] $filteringInstance)
    {
        if ($null -ne $filteringInstance -and ($null -ne $filteringInstance.DestinationPath -or
            $filteringInstance.KB -or $filteringInstance.Url -or -not $filteringInstance._exist))
        {
            New-ArgumentException -ArgumentName 'Path' -Message $this.localizedData.InvalidFilter
        }

        if ($null -eq $filteringInstance -or $null -eq $filteringInstance.Path)
        {
            Write-Warning -Message $this.localizedData.SpecifyPath
            return @()
        }

        if ([System.String]::IsNullOrWhiteSpace($filteringInstance.Path))
        {
            New-ArgumentException -ArgumentName 'Path' -Message $this.localizedData.InvalidFilter
        }

        $lookup = @{
            Path             = $filteringInstance.Path
            SourceCredential = $filteringInstance.SourceCredential
            ErrorAction      = 'Stop'
        }

        $results = @()
        try
        {
            $files = Find-SqlDscServerUpdatePackage @lookup
            $results = foreach ($file in $files)
            {
                $this.NewExportInstance(@{
                    DestinationPath = $file.FilePath
                    KB              = $file.KB
                    _exist          = $true
                })
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ExportFailed -f $filteringInstance.Path) -ErrorRecord $_
        }

        return @($results)
    }
}
