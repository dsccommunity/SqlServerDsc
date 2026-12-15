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

foreach ($eventFilter in $eventFilters)
{
    $logName = $eventFilter.LogName
    Write-Information -InformationAction 'Continue' -MessageData "Recent events in $logName (up to 50)"

    try
    {
        $events = Get-WinEvent -FilterHashtable $eventFilter -MaxEvents 50 -ErrorAction 'Stop'
    }
    catch
    {
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound,*')
        {
            Write-Information -InformationAction 'Continue' -MessageData 'No matching events.'
        }
        else
        {
            Write-Warning -Message "Could not read ${logName}. $($_.Exception.Message)"
        }

        continue
    }

    $eventSummary = $events | Format-Table -Property @(
        @{ Label = 'Time (UTC)'; Expression = { $_.TimeCreated.ToUniversalTime().ToString('o') } }
        'Id'
        'LevelDisplayName'
        'RecordId'
        'ProcessId'
        'ActivityId'
    ) -AutoSize
    Write-Information -InformationAction 'Continue' -MessageData ($eventSummary | Out-String -Width 180)

    # BEGIN TEMPORARY WINRM/CIM DIAGNOSTICS (#2524)
    if ($logName -in @('Microsoft-Windows-WinRM/Operational', 'Microsoft-Windows-DSC/Operational'))
    {
        foreach ($event in $events)
        {
            try
            {
                [xml] $eventXml = $event.ToXml()
                $eventCodes = foreach ($field in @($eventXml.Event.EventData.Data))
                {
                    if ($field -is [System.Xml.XmlElement] -and
                        $field.GetAttribute('Name') -match '^(ErrorCode|Win32ErrorCode|HResult|ResultCode|StatusCode|FaultCode)$' -and
                        $field.InnerText -match '^(0[xX][0-9a-fA-F]{1,8}|-?[0-9]{1,10})$')
                    {
                        '{0}={1}' -f $field.GetAttribute('Name'), $field.InnerText
                    }
                }

                $registryKeyDeleted = $event.Message -like '*registry key that has been marked for deletion*' -or
                    $eventXml.OuterXml -match '(?i)(?<![0-9a-f])(?:0x800703fa|2147943418|-2147023878)(?![0-9a-f])'

                Write-Verbose -Verbose -Message (
                    '[WINRM-CIM][Event] {0:o} log={1} id={2} record={3} codes={4} registryKeyDeleted={5}' -f
                    $event.TimeCreated.ToUniversalTime(), $logName, $event.Id, $event.RecordId,
                    ($eventCodes -join ','), $registryKeyDeleted
                )
            }
            catch
            {
                Write-Verbose -Verbose -Message (
                    '[WINRM-CIM][Event] Unable to inspect event id={0} record={1} type={2}' -f
                    $event.Id, $event.RecordId, $_.Exception.GetType().FullName
                )
            }
        }
    }
    # END TEMPORARY WINRM/CIM DIAGNOSTICS (#2524)
}
