<#
    .SYNOPSIS
        Removes one verified SQL Server update package file.

    .DESCRIPTION
        Locks the destination during verification and removal. If another
        operation holds the lock, try again after it finishes. The command
        verifies the package identity and signature before it removes the file.
        A missing file requires no action. The command does not uninstall the
        update or remove other files in the directory.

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

        $description = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteDescription -f $FilePath
        $confirmation = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteConfirmation -f $FilePath
        $caption = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_DeleteCaption

        if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
        {
            return
        }

        # Inspect the actual file after confirmation so that a replacement
        # during the interactive prompt cannot bypass verification.
        try
        {
            Use-SqlServerUpdateFilePath -Path $FilePath -SourceCredential $SourceCredential -WhatIf:$false -Confirm:$false -Operation {
                param
                (
                    [Parameter()]
                    [System.String]
                    $nativePath
                )

                # A missing destination needs no lock, even if its folder is absent.
                if (-not (Test-Path -LiteralPath $nativePath -ErrorAction 'Stop'))
                {
                    return
                }

                Use-SqlServerUpdatePackageLock -FilePath $nativePath -Confirm:$false -ErrorAction 'Stop' -Operation {
                    try
                    {
                        $file = Get-Item -LiteralPath $nativePath -ErrorAction 'Stop'
                    }
                    catch [System.Management.Automation.ItemNotFoundException]
                    {
                        # Another withdrawal completed before we acquired the lock.
                        return
                    }

                    if ($file -isnot [System.IO.FileInfo] -or
                        -not (Test-SqlDscServerUpdatePackage -FilePath $nativePath -ErrorAction 'Stop'))
                    {
                        $message = $script:localizedData.Remove_SqlDscServerUpdatePackageFile_InvalidPackage -f $nativePath
                        $exception = New-Exception -Message $message
                        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'RSDSSUPF0001' -ErrorCategory 'InvalidData' -TargetObject $nativePath
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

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
