<#
    .SYNOPSIS
        Gets the identity and build of a SQL Server update executable.

    .DESCRIPTION
        Reads the embedded package metadata and servicing branch information.
        An optional Microsoft builds workbook can supply a missing update type
        for the exact build and KB. This command does not check the signature
        or run the executable. If a file is invalid or unreadable, the command
        reports the error and checks the next file. Use **ErrorAction** Stop
        to stop at the first error.

    .PARAMETER FilePath
        Specifies the local or network path of one update executable.

    .PARAMETER BuildReferencePath
        Specifies a local or shared Microsoft builds workbook.

    .PARAMETER SourceCredential
        Specifies the account that can read the package and workbook on network shares.

    .EXAMPLE
        Get-SqlDscServerUpdatePackage -FilePath 'C:\Updates\SQLServer2022-KB5022375-x64.exe'

        Returns the build, servicing branch and KB from the package.

    .EXAMPLE
        Get-SqlDscServerUpdatePackage -FilePath 'C:\Updates\Update.exe' -BuildReferencePath 'C:\Updates\SQLServerBuilds.xlsx'

        Reads the package and uses the workbook if the servicing branch is missing.

    .INPUTS
        `System.String`

        The executable path.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        The package version, KB, update type, servicing branch and path.
#>
function Get-SqlDscServerUpdatePackage
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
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
        $SourceCredential
    )

    process
    {
        try
        {
            $package = Use-SqlServerUpdateFilePath -Path $FilePath -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                param
                (
                    [Parameter()]
                    [System.String]
                    $nativePath
                )

                Get-SqlServerUpdateFileIdentity -FilePath $nativePath -ErrorAction 'Stop'
            } -ErrorAction 'Stop'

            if ($null -ne $package -and $BuildReferencePath -and $package.UpdateType -eq 'Unknown')
            {
                $referenceParameters = @{
                    BuildReferencePath = $BuildReferencePath
                    SourceCredential   = $SourceCredential
                    KB                 = $package.KB
                    Version            = $package.Version
                    ErrorAction        = 'Stop'
                }

                $reference = @(Find-SqlDscServerUpdatePackage @referenceParameters)
                if ($reference.Count -eq 1)
                {
                    $package.UpdateType = $reference[0].UpdateType
                    $package.ServicingBranch = $reference[0].ServicingBranch
                    $package.UpdateLevel = $reference[0].UpdateLevel
                }
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $package)
        {
            $message = $script:localizedData.Get_SqlDscServerUpdatePackage_InvalidPackage -f $FilePath
            $exception = New-Exception -Message $message
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSDSSUP0001' -ErrorCategory 'InvalidData' -TargetObject $FilePath
            $PSCmdlet.WriteError($errorRecord)
            return
        }

        return $package
    }
}
