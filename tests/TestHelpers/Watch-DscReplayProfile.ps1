<#
    .SYNOPSIS
        Samples the RunAs profile and DSC host processes in a background job.

    .DESCRIPTION
        Record changes only. Do not query CIM in the test process between Get and Test.

    .PARAMETER Account
        Local test account for the resource.

    .EXAMPLE
        Start-Job -FilePath ./tests/TestHelpers/Watch-DscReplayProfile.ps1 -ArgumentList 'SqlInstall'

    .INPUTS
        None.

    .OUTPUTS
        System.String. Timestamped changes to the profile or host processes.
#>
[CmdletBinding()]
[OutputType([System.String])]
param
(
    [Parameter(Mandatory = $true)]
    [ValidateSet('SqlInstall', 'SqlAdmin')]
    [System.String]
    $Account
)

$ErrorActionPreference = 'Stop'
$identity = [System.Security.Principal.NTAccount]::new([System.Environment]::MachineName, $Account)
$sid = $identity.Translate([System.Security.Principal.SecurityIdentifier]).Value
$previous = $null
$timer = [System.Diagnostics.Stopwatch]::StartNew()

while ($timer.Elapsed.TotalMinutes -lt 120)
{
    $started = [System.DateTime]::UtcNow
    $loaded = 'unknown'
    $references = 'unknown'

    try
    {
        $userProfile = Get-CimInstance -ClassName Win32_UserProfile -Filter "SID='$sid'" -Property Loaded, RefCount
        if ($null -ne $userProfile)
        {
            $loaded = $userProfile.Loaded
            $references = $userProfile.RefCount
        }
    }
    catch
    {
        $loaded = 'unavailable'
    }

    $keys = [Microsoft.Win32.Registry]::Users.GetSubKeyNames()
    $hosts = foreach ($process in (Get-Process -Name wsmprovhost, WmiPrvSE -ErrorAction SilentlyContinue | Sort-Object -Property Id))
    {
        try
        {
            '{0}/{1}@{2:o}' -f $process.ProcessName, $process.Id, $process.StartTime.ToUniversalTime()
        }
        catch
        {
            '{0}/exited-or-inaccessible' -f $process.Id
        }
        finally
        {
            $process.Dispose()
        }
    }

    $state = 'account={0} loaded={1} refCount={2} hku={3} classes={4} hosts={5}' -f
        $Account, $loaded, $references, ($keys -contains $sid), ($keys -contains ($sid + '_Classes')), ($hosts -join ',')

    if ($state -ne $previous)
    {
        '[WINRM-CIM][Profile] {0:o} sampleMs={1:F0} {2}' -f $started, ([System.DateTime]::UtcNow - $started).TotalMilliseconds, $state
        $previous = $state
    }

    Start-Sleep -Milliseconds 250
}
