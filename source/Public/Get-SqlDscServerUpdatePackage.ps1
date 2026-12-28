<#
    .SYNOPSIS
        Gets the identity and build of a SQL Server update executable.

    .DESCRIPTION
        Reads the embedded package metadata and servicing branch information.
        An optional Microsoft builds workbook can supply a missing update type
        for the exact build and KB. This command does not check the signature
        or run the executable.

    .PARAMETER FilePath
        Specifies the local or network path of one update executable.

    .PARAMETER BuildReferencePath
        Specifies a local copy of the Microsoft builds workbook.

    .PARAMETER SourceCredential
        Specifies the account that can access the network share.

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
                $reference = @(Find-SqlDscServerUpdatePackage -BuildReferencePath $BuildReferencePath -KB $package.KB -Version $package.Version -ErrorAction 'Stop')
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
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($null -eq $package)
        {
            $message = $script:localizedData.Get_SqlDscServerUpdatePackage_InvalidPackage -f $FilePath
            $exception = New-Exception -Message $message
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSDSSUP0001' -ErrorCategory 'InvalidData' -TargetObject $FilePath
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        return $package
    }
}
