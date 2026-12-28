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
        Specifies a local copy of the Microsoft builds workbook. With Path,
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
        Specifies the account that can access the network share.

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
                $responseStream = $response.RawContentStream
                try
                {
                    Read-SqlServerUpdateBuildReference -Stream $responseStream -Source 'Online' -ErrorAction 'Stop'
                }
                finally
                {
                    $responseStream.Dispose()
                }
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
                    try
                    {
                        Read-SqlServerUpdateBuildReference -Stream $stream -Source 'Workbook' -ErrorAction 'Stop'
                    }
                    finally
                    {
                        $stream.Dispose()
                    }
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
