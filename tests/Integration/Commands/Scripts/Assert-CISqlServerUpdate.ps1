<#
    .SYNOPSIS
        Checks the observed build and reboot requirement in a servicing test.

    .DESCRIPTION
        Records the outcome reported by the installer, when available. Checks
        the bundled pending restart command and queries the running instance
        for the expected build, servicing branch and Knowledge Base identifier.
        Stops the test if a restart or an unexpected build blocks further work.

    .PARAMETER ExpectedVersion
        The expected four-part Database Engine version.

    .PARAMETER ExpectedKB
        The expected Knowledge Base identifier. Omit for an RTM build.

    .PARAMETER ExpectedBranch
        The expected servicing branch.

    .PARAMETER Result
        The result returned by an update installation command, when available.

    .PARAMETER RemainingCoverage
        Scenarios that cannot proceed if Windows needs a restart.

    .EXAMPLE
        ./Assert-CISqlServerUpdate.ps1 -ExpectedVersion 16.0.1000.6 -ExpectedBranch Rtm

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
[OutputType()]
param
(
    [Parameter(Mandatory = $true)]
    [System.Version]
    $ExpectedVersion,

    [Parameter()]
    [System.String]
    $ExpectedKB,

    [Parameter(Mandatory = $true)]
    [ValidateSet('Rtm', 'Gdr', 'CumulativeUpdate')]
    [System.String]
    $ExpectedBranch,

    [Parameter()]
    [System.Management.Automation.PSObject]
    $Result,

    [Parameter()]
    [System.String]
    $RemainingCoverage = 'Verification of the running build and the remaining tests in this job'
)

$sqlServerDsc = Get-Module -Name 'SqlServerDsc'

if (-not $sqlServerDsc)
{
    throw 'Import the built SqlServerDsc module before checking SQL Server servicing.'
}

if ($null -ne $Result)
{
    $outcome = $Result | Select-Object -Property InstanceName, PreviousVersion, TargetVersion, InstalledVersion, Status,
        ExitCode, RebootRequired, LogPath
    Write-Information -MessageData ($outcome | ConvertTo-Json -Compress) -InformationAction 'Continue'
}

$pendingRestart = & $sqlServerDsc { Test-PendingRestart -ErrorAction 'Stop' }

if ($pendingRestart -or ($null -ne $Result -and $Result.RebootRequired))
{
    throw "Windows requires a reboot. Outstanding coverage in this job includes $RemainingCoverage."
}

$observed = Get-SqlDscDatabaseEngineBuild -InstanceName $env:SQLSERVICING_INSTANCE -ErrorAction 'Stop'

if ($observed.Status -ne 'Running' -or
    $observed.Version -ne $ExpectedVersion -or
    $observed.ServicingBranch -ne $ExpectedBranch -or
    [System.String] $observed.KB -ne [System.String] $ExpectedKB)
{
    throw ("Expected build {0} ({1}, {2}) on {3}. Observed {4} ({5}, {6}), status {7}." -f
        $ExpectedVersion, $ExpectedBranch, $ExpectedKB, $env:SQLSERVICING_INSTANCE,
        $observed.Version, $observed.ServicingBranch, $observed.KB, $observed.Status)
}

$servicing = "$ExpectedBranch $ExpectedKB".TrimEnd()
Write-Information -MessageData "Verified SQL Server build $ExpectedVersion ($servicing). Windows does not require a reboot." -InformationAction 'Continue'
