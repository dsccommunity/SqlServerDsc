<#
    .SYNOPSIS
        Removes one verified SQL Server update package file.

    .DESCRIPTION
        Verifies the package identity and signature, then removes the specified
        file. A missing file requires no action. The command does not uninstall
        the update or remove other files in the directory.

    .PARAMETER FilePath
        Specifies the local or network package path.

    .PARAMETER SourceCredential
        Specifies the account that can access the network share.

    .PARAMETER Force
        Suppresses confirmation except when the caller uses Confirm explicitly.

    .EXAMPLE
        Remove-SqlDscServerUpdatePackageFile -FilePath 'C:\Updates\SQLServer2022-KB5022375-x64.exe' -Force

        Removes a single package file after it passes verification.

    .INPUTS
        `System.String`

        The package file path.

    .OUTPUTS
        None.
#>
function Remove-SqlDscServerUpdatePackageFile
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $FilePath,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    process
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }

        $removeCmdlet = $PSCmdlet
        try
        {
            Use-SqlServerUpdateFilePath -Path $FilePath -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                param
                (
                    [Parameter()]
                    [System.String]
                    $nativePath
                )

                try
                {
                    $file = Get-Item -LiteralPath $nativePath -ErrorAction 'Stop'
                }
                catch [System.Management.Automation.ItemNotFoundException]
                {
                    return
                }

                $description = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteDescription -f $nativePath
                $confirmation = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteConfirmation -f $nativePath
                $caption = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteCaption

                $package = $null
                if ($file -is [System.IO.FileInfo])
                {
                    $package = Test-SqlDscServerUpdatePackage -FilePath $nativePath -ErrorAction 'Stop'
                }

                if (-not $package)
                {
                    $message = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_InvalidPackage -f $nativePath
                    $exception = New-Exception -Message $message
                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'RSDSSUPF0001' -ErrorCategory 'InvalidData' -TargetObject $nativePath
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                if ($removeCmdlet.ShouldProcess($description, $confirmation, $caption))
                {
                    Remove-Item -LiteralPath $nativePath -ErrorAction 'Stop'
                }
            } -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
