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
        checksum mismatch prevents publication. Use `Absent` to remove a verified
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

    .PARAMETER Ensure
        Use `Present` (the default) with **KB** or **Url** to keep an approved file. Use
        `Absent` to remove only that file.

    .PARAMETER KB
        Specify the Microsoft KB number, for example `KB5042211`. For `Present`, specify
        either **KB** or **Url**.

    .PARAMETER Url
        Specify an HTTPS URL. Keep the original SQL Server file name with its
        KB number in the URL or in **DestinationPath**. For `Present`, specify either **Url** or **KB**.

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

    [DscProperty()]
    [Ensure]
    $Ensure = [Ensure]::Present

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

        if ($this.Ensure -eq [Ensure]::Absent)
        {
            $properties.Remove('KB')
            return
        }

        # Compare the verified KB observed at the destination with the approved KB.
        # Without a source, Get can still inspect the file, but Present cannot be enforced.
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
            Ensure = [Ensure]::Absent
        }

        try
        {
            $lookup = @{
                Path             = $properties.DestinationPath
                SourceCredential = $this.SourceCredential
                Force            = $true
                ErrorAction      = 'Stop'
            }

            $file = Use-SqlServerUpdateFilePath @lookup -Operation {
                param
                (
                    [Parameter(Mandatory = $true)]
                    [System.String]
                    $NativePath
                )

                try
                {
                    Get-Item -LiteralPath $NativePath -ErrorAction 'Stop'
                }
                catch [System.Management.Automation.ItemNotFoundException]
                {
                    # A missing destination is a known state.
                    return
                }
            }

            if ($file)
            {
                $state.Ensure = [Ensure]::Present
                $inspect = @{
                    FilePath         = $properties.DestinationPath
                    SourceCredential = $this.SourceCredential
                    ErrorAction      = 'Stop'
                }

                if (Test-SqlDscServerUpdatePackage @inspect)
                {
                    $metadata = Get-SqlDscServerUpdatePackage @inspect
                    $state.KB = $metadata.KB

                    if ($this.Ensure -eq [Ensure]::Present -and -not ($this.KB -or $this.Url))
                    {
                        $state.Reasons = @(
                            @{
                                Code   = 'SqlServerUpdatePackageFile:SqlServerUpdatePackageFile:SourceRequired'
                                Phrase = $this.localizedData.InvalidSource
                            }
                        )
                    }
                }
                elseif ($this.Ensure -eq [Ensure]::Present)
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

        if ($this.Ensure -eq [Ensure]::Present)
        {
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
            if ($this.Ensure -eq [Ensure]::Absent)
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
            $filteringInstance.KB -or $filteringInstance.Url -or $filteringInstance.Ensure -ne [Ensure]::Present))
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
                    Ensure          = [Ensure]::Present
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
