<#
    .SYNOPSIS
        Tests a SQL Server update package's identity and signature.

    .DESCRIPTION
        Checks that the file is a SQL Server update and has a valid Microsoft
        signature. It can compare the identity with a KB, URL, build or
        update type. Specify Online to check any available Microsoft SHA-256.

    .PARAMETER FilePath
        Specifies the path to one local or network package file.

    .PARAMETER BuildReferencePath
        Specifies a Microsoft builds workbook to classify a package when the
        embedded servicing branch is missing.

    .PARAMETER SourceCredential
        Specifies the account that can read the package and workbook on network shares.

    .PARAMETER KB
        Specifies the expected KB number. The KB prefix is optional.

    .PARAMETER Url
        Specifies an HTTPS URL whose executable name identifies the expected
        KB. With **Online**, the command uses only the Microsoft checksum
        for this exact URL. It does not download the file at that URL.

    .PARAMETER Version
        Specifies the exact four-part build to match.

    .PARAMETER UpdateType
        Specifies the expected servicing update type.

    .PARAMETER Online
        Makes an explicit lookup in the Microsoft Update Catalog to compare
        the published SHA-256 checksum, when available.

    .EXAMPLE
        Test-SqlDscServerUpdatePackage -FilePath 'C:\Updates\Update.exe' -KB 'KB5022375' -Version '16.0.4003.1'

        Returns whether the package has a valid signature and the expected identity.

    .EXAMPLE
        Test-SqlDscServerUpdatePackage -FilePath 'C:\Updates\Update.exe' -Online

        Checks the signature and any SHA-256 checksum available from Microsoft.

    .INPUTS
        `System.String`

        The executable path.

    .OUTPUTS
        `System.Boolean`

        Whether this is a valid package that meets the supplied requirements.
#>
function Test-SqlDscServerUpdatePackage
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $FilePath,

        [Parameter()]
        [System.String]
        $BuildReferencePath,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential,

        [Parameter()]
        [ValidatePattern('^(?:KB)?\d{6,8}$')]
        [System.String]
        $KB,

        [Parameter()]
        [System.Uri]
        $Url,

        [Parameter()]
        [ValidateScript({ $_.Revision -ge 0 })]
        [System.Version]
        $Version,

        [Parameter()]
        [ValidateSet('Gdr', 'CumulativeUpdate', 'CumulativeUpdateGdr')]
        [System.String]
        $UpdateType,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Online
    )

    process
    {
        try
        {
            $expectedKb = if ($KB)
            {
                'KB' + ($KB -replace '^KB', '')
            }
            $urlKb = $null
            if ($Url)
            {
                $urlKb = Get-SqlServerUpdateKbFromUrl -Url $Url -ErrorAction 'Stop'
                if (-not $urlKb)
                {
                    $message = $script:localizedData.Test_SqlDscServerUpdatePackage_InvalidUrl -f 'Url'
                    $exception = New-Exception -Message $message
                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'TSDSSUP0001' -ErrorCategory 'InvalidArgument' -TargetObject 'Url'
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }
            }

            $requirements = @{
                BuildReferencePath = $BuildReferencePath
                Version = $Version
                UpdateType = $UpdateType
                Online = $Online.IsPresent
            }

            return Use-SqlServerUpdateFilePath -Path $FilePath -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                param
                (
                    [Parameter()]
                    [System.String]
                    $nativePath
                )

                $getParameters = @{
                    FilePath = $nativePath
                    ErrorAction = 'Stop'
                }

                if ($requirements.BuildReferencePath)
                {
                    $getParameters['BuildReferencePath'] = $requirements.BuildReferencePath
                    $getParameters['SourceCredential'] = $SourceCredential
                }

                try
                {
                    $package = Get-SqlDscServerUpdatePackage @getParameters
                }
                catch
                {
                    if ($_.FullyQualifiedErrorId -like 'GSDSSUP0001,*' -or
                        $_.Exception -is [System.Management.Automation.ItemNotFoundException] -or
                        $_.Exception -is [System.IO.DirectoryNotFoundException])
                    {
                        return $false
                    }

                    $PSCmdlet.ThrowTerminatingError($_)
                }

                if (($expectedKb -and $package.KB -ne $expectedKb) -or ($urlKb -and $package.KB -ne $urlKb) -or
                    ($requirements.Version -and $package.Version -ne $requirements.Version) -or
                    ($requirements.UpdateType -and $package.UpdateType -ne $requirements.UpdateType))
                {
                    return $false
                }

                $expectedChecksum = $null
                if ($requirements.Online)
                {
                    $catalogFile = Get-SqlServerUpdateCatalogFile -KB $package.KB -Url $Url -Optional -ErrorAction 'Stop'
                    if ($catalogFile)
                    {
                        $expectedChecksum = $catalogFile.Sha256
                    }
                }

                return Test-SqlServerUpdatePublisher -FilePath $nativePath -KB $package.KB -Sha256 $expectedChecksum -ErrorAction 'Stop'
            } -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }
    }
}
