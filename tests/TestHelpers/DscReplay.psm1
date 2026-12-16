$script:localizedData = Import-PowerShellDataFile -Path "$PSScriptRoot/en-US/DscReplay.strings.psd1"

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
        Adds the configured delay before the next DSC operation.

    .DESCRIPTION
        Skip the sleep for the control. Report the time since the preceding operation returned.

    .PARAMETER ConfigurationName
        DSC configuration under test.

    .PARAMETER Before
        Next DSC operation, either Get or Test.

    .PARAMETER PreviousEnd
        UTC time at which Apply or Get returned. Use null if the operation failed.

    .EXAMPLE
        Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded

    .EXAMPLE
        Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Wait-DscReplayStep
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $ConfigurationName,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Get', 'Test')]
        [System.String]
        $Before,

        [Parameter()]
        [System.Nullable[System.DateTime]]
        $PreviousEnd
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
    $gap = if ($null -ne $PreviousEnd)
    {
        [System.Math]::Round(($now - $PreviousEnd).TotalMilliseconds)
    }
    else
    {
        'unknown'
    }

    $interval = if ($Before -eq 'Get') { 'applyToGetMs' } else { 'getToTestMs' }
    Write-Information -InformationAction Continue -MessageData (
        $script:localizedData.Delay -f $now, $ConfigurationName, $seconds, $interval, $gap
    )
}

<#
    .SYNOPSIS
        Downloads the Reporting Services installer for the DSC replay.

    .DESCRIPTION
        Retry a temporary download failure twice. Only move a completed download
        to the path that the integration tests use for the installer.

    .PARAMETER Uri
        Installer download address.

    .PARAMETER Path
        Destination file on the build agent.

    .EXAMPLE
        Save-DscReplayMedia -Uri $sourceMediaUrl -Path $mediaPath

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Save-DscReplayMedia
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    $description = $script:localizedData.Download -f $Path
    $confirmation = $script:localizedData.ConfirmDownload -f $Path
    if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $script:localizedData.DownloadCaption))
    {
        return
    }

    $ProgressPreference = 'SilentlyContinue'
    $ErrorActionPreference = 'Stop'
    for ($attempt = 1; $attempt -le 3; $attempt++)
    {
        $partial = '{0}.{1}.partial' -f $Path, [System.Guid]::NewGuid()
        try
        {
            try
            {
                Invoke-WebRequest -Uri $Uri -OutFile $partial -UseBasicParsing -TimeoutSec 300 -ErrorAction Stop
                if ((Get-Item -LiteralPath $partial).Length -eq 0)
                {
                    throw [System.IO.IOException]::new($script:localizedData.EmptyDownload)
                }
            }
            catch
            {
                $exception = $_.Exception
                $transient = $exception -is [System.IO.IOException] -or
                    $exception -is [System.Net.Sockets.SocketException] -or
                    $exception -is [System.TimeoutException] -or
                    $exception -is [System.Net.WebException] -or
                    $exception.GetType().FullName -eq 'System.Net.Http.HttpRequestException'

                if ($exception.PSObject.Properties['Response'] -and $null -ne $exception.Response)
                {
                    $status = [System.Int32] $exception.Response.StatusCode
                    $transient = $status -in @(408, 429) -or $status -ge 500
                }

                if (-not $transient -or $attempt -eq 3)
                {
                    throw
                }

                $seconds = 5 * $attempt
                Write-Warning -Message ($script:localizedData.Retry -f $attempt, $exception.GetType().Name, $seconds)
                Start-Sleep -Seconds $seconds
                continue
            }

            Move-Item -LiteralPath $partial -Destination $Path
            return
        }
        finally
        {
            Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        }
    }
}

Export-ModuleMember -Function ConvertTo-DscReplayEvent, Wait-DscReplayStep, Save-DscReplayMedia
