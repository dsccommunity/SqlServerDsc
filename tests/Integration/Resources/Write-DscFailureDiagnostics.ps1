<#
    .SYNOPSIS
        Writes diagnostics for a failed DSC integration job.

    .DESCRIPTION
        Logs the job attempt, service status, and recent Windows event metadata
        so that CI failures can be compared across job attempts.

    .EXAMPLE
        ./tests/Integration/Resources/Write-DscFailureDiagnostics.ps1

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
param ()

$collectionTime = [System.DateTime]::UtcNow
Write-Information -InformationAction 'Continue' -MessageData (
    'Job attempt: {0}. Image: {1} {2}. Collection time (UTC): {3:o}.' -f
    $env:SYSTEM_JOBATTEMPT, $env:ImageOS, $env:ImageVersion, $collectionTime
)

$serviceStatus = Get-Service -Name 'WinRM', 'Winmgmt', 'ProfSvc' -ErrorAction 'Continue'
$serviceSummary = $serviceStatus | Format-Table -Property Name, Status -AutoSize
Write-Information -InformationAction 'Continue' -MessageData ($serviceSummary | Out-String)

# Limit the search to the job timeout. Do not write raw event messages or payloads.
$startTime = $collectionTime.AddHours(-2)
$eventFilters = @(
    @{
        LogName      = 'Application'
        ProviderName = 'Microsoft-Windows-User Profiles Service'
        Id           = 1530
        StartTime    = $startTime
    }
    @{
        LogName   = 'Microsoft-Windows-User Profile Service/Operational'
        StartTime = $startTime
    }
    @{
        LogName   = 'Microsoft-Windows-WinRM/Operational'
        Level     = 1, 2, 3
        StartTime = $startTime
    }
    @{
        LogName   = 'Microsoft-Windows-DSC/Operational'
        Level     = 1, 2, 3
        StartTime = $startTime
    }
)

Import-Module -Name "$PSScriptRoot/../../TestHelpers/DscReplay.psm1" -ErrorAction Stop
$accounts = @{}
foreach ($name in @('SqlInstall', 'SqlAdmin'))
{
    try
    {
        $identity = [System.Security.Principal.NTAccount]::new([System.Environment]::MachineName, $name)
        $accounts[$name] = $identity.Translate([System.Security.Principal.SecurityIdentifier]).Value
    }
    catch
    {
        Write-Warning -Message "No SID available for $name."
    }
}

# The initial queries locate failures. Query the full interval separately so that the
# 50 most recent events cannot displace the profile loads that preceded a failure.
$queries = [System.Collections.Generic.Queue[hashtable]]::new()
foreach ($eventFilter in $eventFilters)
{
    $queries.Enqueue($eventFilter)
}

$failureTimes = [System.Collections.Generic.List[System.DateTime]]::new()
while ($queries.Count -gt 0)
{
    $eventFilter = $queries.Dequeue()
    $logName = $eventFilter.LogName
    $window = $eventFilter.ContainsKey('EndTime')
    $limit = if ($window) { 500 } else { 50 }
    Write-Information -InformationAction Continue -MessageData (
        'Events in {0} from {1:o} to {2:o} (up to {3})' -f
        $logName, $eventFilter.StartTime, $eventFilter.EndTime, $limit
    )

    try
    {
        $events = Get-WinEvent -FilterHashtable $eventFilter -MaxEvents $limit -ErrorAction Stop
    }
    catch
    {
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound,*')
        {
            Write-Information -InformationAction Continue -MessageData 'No matching events.'
        }
        else
        {
            Write-Warning -Message ('Could not read {0}. {1}' -f $logName, $_.Exception.GetType().Name)
        }

        continue
    }

    foreach ($record in $events)
    {
        try
        {
            $summary = ConvertTo-DscReplayEvent -Event $record -Accounts $accounts
            $json = $summary | ConvertTo-Json -Compress
            Write-Information -InformationAction Continue -MessageData "[WINRM-CIM][Event] $logName $json"

            $shellFailed = $logName -eq 'Microsoft-Windows-WinRM/Operational' -and $record.Id -eq 12
            $keyDeleted = $logName -in @('Microsoft-Windows-DSC/Operational', 'Microsoft-Windows-WinRM/Operational') -and
                $summary.RegistryKeyDeleted

            if (-not $window -and ($shellFailed -or $keyDeleted))
            {
                $failure = $record.TimeCreated.ToUniversalTime()
                # The two channels can report the same failure in either order.
                if (-not $failureTimes.Where({ [System.Math]::Abs(($_ - $failure).TotalSeconds) -le 1 }, 'First'))
                {
                    $failureTimes.Add($failure)
                    foreach ($channel in $eventFilters)
                    {
                        if ($channel.LogName -ne 'Application')
                        {
                            $queries.Enqueue(@{
                                LogName   = $channel.LogName
                                StartTime = $failure.AddSeconds(-15)
                                EndTime   = $failure.AddSeconds(15)
                            })
                        }
                    }
                }
            }
        }
        catch
        {
            Write-Warning -Message ('Could not inspect record {0}. {1}' -f $record.RecordId, $_.Exception.GetType().Name)
        }
    }
}
