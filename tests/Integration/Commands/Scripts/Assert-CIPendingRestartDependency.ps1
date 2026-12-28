<#
    .SYNOPSIS
        Checks the pending restart command bundled with SqlServerDsc.

    .DESCRIPTION
        On the Windows CI agent, verifies the registry provider can detect
        empty and populated Component-Based Servicing and Windows Update
        reboot keys through the bundled module. Redirects HKLM in the
        module's test scope to temporary keys under HKCU.

    .EXAMPLE
        ./Assert-CIPendingRestartDependency.ps1

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
[OutputType()]
param ()

$sqlServerDsc = Get-Module -Name 'SqlServerDsc'
$common = & $sqlServerDsc { (Get-Command -Name 'Test-PendingRestart' -ErrorAction 'Stop').Module }

if ($common.Name -ne 'DscResource.Common' -or
    -not $common.ModuleBase.StartsWith($sqlServerDsc.ModuleBase + [System.IO.Path]::DirectorySeparatorChar,
        [System.StringComparison]::OrdinalIgnoreCase))
{
    throw 'The SqlServerDsc module does not use its bundled DscResource.Common.'
}

$fixture = 'Software\SqlServerDscRestartTest_{0}' -f [System.Guid]::NewGuid().ToString('N')
$fixtureRoot = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($fixture)

try
{
    & $common {
        param
        (
            [Microsoft.Win32.RegistryKey]
            $FixtureRoot,

            [System.String]
            $Fixture
        )

        $null = New-PSDrive -Name 'HKLM' -PSProvider 'Registry' -Root "HKEY_CURRENT_USER\$Fixture" -Scope 'Local' -ErrorAction 'Stop'

        $markers = @{
            ComponentBasedServicing = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
            WindowsUpdate           = 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        }

        foreach ($check in $markers.Keys)
        {
            $path = $markers[$check]

            if (Test-PendingRestart -Check $check -ErrorAction 'Stop')
            {
                throw "DscResource.Common incorrectly detects a $check reboot with no marker key."
            }

            $markerKey = $FixtureRoot.CreateSubKey($path)

            try
            {
                if (-not (Test-PendingRestart -Check $check -ErrorAction 'Stop') -or
                    -not (Test-PendingRestart -ErrorAction 'Stop'))
                {
                    throw "DscResource.Common misses an empty $check reboot key. Use a release that fixes DscResource.Common #192."
                }

                $markerKey.SetValue('TestValue', 1, [Microsoft.Win32.RegistryValueKind]::DWord)

                if (-not (Test-PendingRestart -Check $check -ErrorAction 'Stop'))
                {
                    throw "DscResource.Common misses a populated $check reboot key."
                }
            }
            finally
            {
                $markerKey.Dispose()
                $FixtureRoot.DeleteSubKeyTree($path)
            }
        }
    } $fixtureRoot $fixture
}
finally
{
    $fixtureRoot.Dispose()
    [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree($fixture)
}

Write-Information -MessageData "Verified Component-Based Servicing and Windows Update restart checks in bundled DscResource.Common $($common.Version)." -InformationAction 'Continue'
