<#
    .SYNOPSIS
        Checks the dependency version for SQL Server servicing.

    .DESCRIPTION
        Prevents Setup from running with a released version of
        DscResource.Common that can miss a pending restart.

    .EXAMPLE
        Assert-SqlServerUpdateRestartDetection

        Checks the loaded version used to detect a pending restart.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Assert-SqlServerUpdateRestartDetection
{
    [CmdletBinding()]
    [OutputType()]
    param ()

    try
    {
        $restartCommand = Get-Command -Name 'Test-PendingRestart' -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    # Versions through 0.24.6 have the restart detection bug in issue 192.
    if ($restartCommand.Module.Name -ne 'DscResource.Common' -or
        $restartCommand.Module.Version -le [System.Version] '0.24.6' -or
        $restartCommand.Module.PrivateData.PSData.Prerelease)
    {
        $errorParameters = @{
            Exception     = New-Exception -Message $script:localizedData.Assert_SqlServerUpdateRestartDetection_VersionUnavailable
            ErrorId       = 'ASSURD0001'
            ErrorCategory = 'InvalidOperation'
            TargetObject  = $restartCommand.Module.Version
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }
}
