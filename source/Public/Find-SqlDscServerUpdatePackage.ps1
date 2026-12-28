<#
    .SYNOPSIS
        Finds SQL Server releases and local update packages.

    .DESCRIPTION
        Lists SQL Server updates from a folder, a local copy of the Microsoft
        builds workbook or the current workbook downloaded from Microsoft.
        Local discovery does not access the internet or verify signatures.

    .PARAMETER Path
        Specifies a directory that contains executable update packages.

    .PARAMETER BuildReferencePath
        Specifies a local or shared Microsoft builds workbook. With Path,
        the reference can supply a missing package servicing branch.

    .PARAMETER Online
        Downloads the current builds workbook from Microsoft.

    .PARAMETER Version
        Filters by version. A two-part or three-part version matches those
        components. A four-part version matches one exact build.

    .PARAMETER KB
        Filters by KB number. The KB prefix is optional.

    .PARAMETER UpdateType
        Filters for Gdr, CumulativeUpdate or CumulativeUpdateGdr.

    .PARAMETER SourceCredential
        Specifies the account that can read the packages and workbook on network shares.

    .EXAMPLE
        Find-SqlDscServerUpdatePackage -Path 'C:\Updates' -Version '16.0' -UpdateType 'Gdr'

        Lists SQL Server 2022 GDR packages in the directory.

    .EXAMPLE
        Find-SqlDscServerUpdatePackage -BuildReferencePath 'C:\Updates\SQLServerBuilds.xlsx' -KB 'KB5022375'

        Searches an offline workbook for the specified release.

    .EXAMPLE
        Find-SqlDscServerUpdatePackage -Online -Version '16.0.4003.1'

        Searches the current Microsoft workbook for the exact build.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        A package or release description for each match.
#>
function Find-SqlDscServerUpdatePackage
{
    [CmdletBinding(DefaultParameterSetName = 'Workbook')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'Directory')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true, ParameterSetName = 'Workbook')]
        [Parameter(ParameterSetName = 'Directory')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $BuildReferencePath,

        [Parameter(Mandatory = $true, ParameterSetName = 'Online')]
        [System.Management.Automation.SwitchParameter]
        $Online,

        [Parameter()]
        [System.Version]
        $Version,

        [Parameter()]
        [ValidatePattern('^(?:KB)?\d{6,8}$')]
        [System.String]
        $KB,

        [Parameter()]
        [ValidateSet('Gdr', 'CumulativeUpdate', 'CumulativeUpdateGdr')]
        [System.String]
        $UpdateType,

        [Parameter(ParameterSetName = 'Workbook')]
        [Parameter(ParameterSetName = 'Directory')]
        [System.Management.Automation.PSCredential]
        $SourceCredential
    )

    if ($KB)
    {
        $KB = 'KB' + ($KB -replace '^KB', '')
    }

    $readWorkbook = {
        param
        (
            [Parameter()]
            [System.IO.Stream]
            $InputStream,

            [Parameter()]
            [System.String]
            $Origin
        )

        $readError = $null
        try
        {
            $releases = Read-SqlServerUpdateBuildReference -Stream $InputStream -Source $Origin -ErrorAction 'Stop'
        }
        catch
        {
            $readError = $_
        }
        finally
        {
            if ($null -ne $InputStream)
            {
                try
                {
                    $InputStream.Dispose()
                }
                catch
                {
                    if ($null -eq $readError)
                    {
                        $readError = $_
                    }
                    else
                    {
                        $message = $script:localizedData.Read_SqlServerUpdateBuildReference_CleanupFailed -f $readError, $_
                        $recommendedAction = if ($null -ne $readError.ErrorDetails)
                        {
                            $readError.ErrorDetails.RecommendedAction
                        }

                        $readError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                        $readError.ErrorDetails.RecommendedAction = $recommendedAction
                    }
                }
            }
        }

        if ($null -ne $readError)
        {
            $PSCmdlet.ThrowTerminatingError($readError)
        }

        return $releases
    }

    try
    {
        $packages = switch ($PSCmdlet.ParameterSetName)
        {
            'Online'
            {
                if (-not $Online.IsPresent)
                {
                    return
                }

                Write-Verbose -Message ($script:localizedData.Find_SqlDscServerUpdatePackage_ReadingWorkbook -f 'https://aka.ms/sqlserverbuilds')
                $response = Invoke-SqlServerUpdateWebRequest -Uri 'https://aka.ms/sqlserverbuilds' -ErrorAction 'Stop'
                & $readWorkbook -InputStream $response.RawContentStream -Origin 'Online'
            }

            'Workbook'
            {
                Write-Verbose -Message ($script:localizedData.Find_SqlDscServerUpdatePackage_ReadingWorkbook -f $BuildReferencePath)
                Use-SqlServerUpdateFilePath -Path $BuildReferencePath -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $nativePath
                    )

                    $stream = [System.IO.File]::OpenRead($nativePath)
                    & $readWorkbook -InputStream $stream -Origin 'Workbook'
                } -ErrorAction 'Stop'
            }

            'Directory'
            {
                Use-SqlServerUpdateFilePath -Path $Path -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $nativePath
                    )

                    # Directory.GetFiles fails if the path does not exist or is unreadable.
                    $files = [System.IO.Directory]::GetFiles($nativePath, '*.exe')
                    foreach ($file in $files)
                    {
                        $getParameters = @{
                            FilePath = $file
                            ErrorAction = 'Stop'
                        }

                        if ($BuildReferencePath)
                        {
                            $getParameters['BuildReferencePath'] = $BuildReferencePath
                            $getParameters['SourceCredential'] = $SourceCredential
                        }

                        try
                        {
                            Get-SqlDscServerUpdatePackage @getParameters
                        }
                        catch
                        {
                            if ($_.FullyQualifiedErrorId -notlike 'GSDSSUP0001,*')
                            {
                                $PSCmdlet.ThrowTerminatingError($_)
                            }
                        }
                    }
                } -ErrorAction 'Stop'
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    foreach ($package in $packages)
    {
        if (($KB -and $package.KB -ne $KB) -or ($UpdateType -and $package.UpdateType -ne $UpdateType))
        {
            continue
        }

        if ($Version)
        {
            $componentCount = 2
            if ($Version.Build -ge 0)
            {
                $componentCount++
            }

            if ($Version.Revision -ge 0)
            {
                $componentCount++
            }

            if ($package.Version.ToString($componentCount) -ne $Version.ToString($componentCount))
            {
                continue
            }
        }

        $package
    }
}
