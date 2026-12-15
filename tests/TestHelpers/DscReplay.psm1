<#
    .SYNOPSIS
        Gets a safe summary of a Windows event for the DSC replay.

    .DESCRIPTION
        Match short Win32 codes only in named result fields. A PID or record number can also be 1018.

    .PARAMETER Event
        Event returned by Get-WinEvent.

    .PARAMETER Accounts
        Map of local test account names to SIDs.

    .EXAMPLE
        ConvertTo-DscReplayEvent -Event $event -Accounts $accounts

    .INPUTS
        None.

    .OUTPUTS
        System.Management.Automation.PSCustomObject. Selected event metadata.
#>
function ConvertTo-DscReplayEvent
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $Event,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $Accounts
    )

    [xml] $eventXml = $Event.ToXml()
    $deleted = $Event.Message -like '*registry key that has been marked for deletion*' -or
        $eventXml.OuterXml -match '(?<![0-9a-f])(?:0x800703fa|2147943418|-2147023878)(?![0-9a-f])'

    $codes = foreach ($field in @($eventXml.Event.EventData.Data))
    {
        if ($field -is [System.Xml.XmlElement] -and
            $field.GetAttribute('Name') -match '^(ErrorCode|Win32ErrorCode|HResult|ResultCode|StatusCode|FaultCode)$' -and
            $field.InnerText -match '^(0x[0-9a-f]{1,8}|-?[0-9]{1,10})$')
        {
            if ($field.InnerText -match '^(1018|0x0*3fa)$')
            {
                $deleted = $true
            }

            '{0}={1}' -f $field.GetAttribute('Name'), $field.InnerText
        }
    }

    $account = 'unknown'
    foreach ($name in $Accounts.Keys)
    {
        $sid = [System.Text.RegularExpressions.Regex]::Escape($Accounts[$name])
        if ($eventXml.OuterXml -match "(?<![\d-])$sid(?![\d-])" -or $eventXml.OuterXml -match "\\$name(?:\\|<)")
        {
            $account = $name
            break
        }
    }

    return [PSCustomObject] @{
        TimeUtc            = $Event.TimeCreated.ToUniversalTime().ToString('o')
        Id                 = $Event.Id
        Level              = $Event.LevelDisplayName
        RecordId           = $Event.RecordId
        ProcessId          = $Event.ProcessId
        ThreadId           = $Event.ThreadId
        ActivityId         = $Event.ActivityId
        RelatedActivityId  = $Event.RelatedActivityId
        Account            = $account
        Codes              = $codes -join ','
        RegistryKeyDeleted = $deleted
    }
}

<#
    .SYNOPSIS
        Adds the configured delay immediately before Test-DscConfiguration.

    .DESCRIPTION
        Keep the control free of sleeps. Report the actual interval since Get returned.

    .PARAMETER ConfigurationName
        DSC configuration under test.

    .PARAMETER GetEnded
        UTC time at which Get-DscConfiguration returned.

    .EXAMPLE
        Wait-DscReplayTest -ConfigurationName $configurationName -GetEnded $script:getEnded

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Wait-DscReplayTest
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $ConfigurationName,

        [Parameter()]
        [System.Object]
        $GetEnded
    )

    if ($env:DSC_REPLAY_DELAY_SECONDS -notin @('0', '1', '3', '5', '15'))
    {
        return
    }

    $seconds = [System.Int32] $env:DSC_REPLAY_DELAY_SECONDS
    if ($seconds -gt 0)
    {
        Start-Sleep -Seconds $seconds
    }

    $now = [System.DateTime]::UtcNow
    $gap = if ($GetEnded -is [System.DateTime])
    {
        [System.Math]::Round(($now - $GetEnded).TotalMilliseconds)
    }
    else
    {
        'unknown'
    }

    Write-Information -InformationAction Continue -MessageData (
        '[WINRM-CIM][Delay] {0:o} config={1} delaySeconds={2} getToTestMs={3}' -f $now, $ConfigurationName, $seconds, $gap
    )
}

Export-ModuleMember -Function ConvertTo-DscReplayEvent, Wait-DscReplayTest
