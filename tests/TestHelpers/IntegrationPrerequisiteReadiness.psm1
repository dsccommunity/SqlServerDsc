<#
    .SYNOPSIS
        Provides readiness checks for integration-test prerequisites.

    .DESCRIPTION
        Waits for the volume belonging to a mounted image to have a drive letter
        and an accessible setup.exe. Storage calls are synchronous; the polling
        deadline cannot interrupt a storage command that is already running.

        For SQL Agent, requires a Running service and a clear startup flag from
        the target instance. Does not use job/session history or retry mutations.
        SQL inspection errors propagate instead of being treated as not-ready.

    .PARAMETER DiskImage
        The mounted image returned by Mount-DiskImage.

    .PARAMETER ServerName
        Host running the publisher instance whose Agent must be ready.

    .PARAMETER InstanceName
        Publisher instance name from the integration configuration.

    .PARAMETER Credential
        Existing integration setup credential with permission to inspect Agent.

    .PARAMETER OperationTimeoutSeconds
        Per-connection and per-query timeout for one Agent observation.

    .PARAMETER TimeoutSeconds
        Polling budget in seconds. Defaults to 60 for media and 120 for Agent.
        The public SQL connection helper has its own status polling and cannot be
        forcibly interrupted by this deadline.

    .PARAMETER PollIntervalSeconds
        Delay between observations, capped to the remaining budget. Defaults to two seconds.
#>

function Get-IntegrationReadinessTime
{
    return [System.Diagnostics.Stopwatch]::GetTimestamp() / [System.Double] [System.Diagnostics.Stopwatch]::Frequency
}

function Wait-SqlIntegrationMediaVolume
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $DiskImage,

        [Parameter()]
        [ValidateRange(0.001, 3600)]
        [System.Double]
        $TimeoutSeconds = 60,

        [Parameter()]
        [ValidateRange(0.001, 60)]
        [System.Double]
        $PollIntervalSeconds = 2
    )

    $startedAt = Get-IntegrationReadinessTime
    $lastObservation = $null

    while ($true)
    {
        $volumes = @(Get-Volume -DiskImage $DiskImage -ErrorAction 'Stop')
        $driveVolumes = @($volumes | Where-Object -FilterScript { $_.DriveLetter -match '^[A-Za-z]$' })

        if ($driveVolumes.Count -gt 1)
        {
            throw [System.InvalidOperationException]::new(
                ('Mounted image "{0}" has ambiguous drive volumes.' -f $DiskImage.DevicePath)
            )
        }

        if ($volumes.Count -eq 0)
        {
            $observation = 'No volume was discovered for the mounted image.'
        }
        elseif ($driveVolumes.Count -eq 0)
        {
            $observation = 'No usable drive letter was assigned to the mounted volume.'
        }
        else
        {
            $driveLetter = [System.String] $driveVolumes[0].DriveLetter
            $drivePath = '{0}:\' -f $driveLetter
            $setupPath = [System.IO.Path]::Combine($drivePath, 'setup.exe')

            try
            {
                $hasSetup = Test-Path -LiteralPath $setupPath -PathType 'Leaf' -ErrorAction 'Stop'
            }
            catch [System.Management.Automation.DriveNotFoundException]
            {
                $hasSetup = $false
            }
            catch [System.Management.Automation.ItemNotFoundException]
            {
                $hasSetup = $false
            }

            if ($hasSetup)
            {
                Write-Verbose -Message ('Mounted image "{0}" is ready at "{1}".' -f $DiskImage.DevicePath, $drivePath)

                return [PSCustomObject] @{
                    DriveLetter = $driveLetter
                    DrivePath   = $drivePath
                }
            }

            $observation = 'The setup.exe file is not accessible at "{0}".' -f $setupPath
        }

        if ($observation -ne $lastObservation)
        {
            Write-Verbose -Message $observation

            foreach ($volume in $volumes)
            {
                Write-Verbose -Message ('Get-Volume: DriveLetter="{0}"; FileSystem="{1}"; HealthStatus="{2}"; OperationalStatus="{3}".' -f $volume.DriveLetter, $volume.FileSystem, $volume.HealthStatus, ($volume.OperationalStatus -join ', '))
            }

            $lastObservation = $observation
        }

        $remainingSeconds = $TimeoutSeconds - ((Get-IntegrationReadinessTime) - $startedAt)

        if ($remainingSeconds -le 0)
        {
            throw [System.TimeoutException]::new(
                ('Timed out waiting for mounted image "{0}" after {1} seconds. {2}' -f $DiskImage.DevicePath, $TimeoutSeconds, $lastObservation)
            )
        }

        $sleepMilliseconds = [System.Math]::Floor([System.Math]::Min($PollIntervalSeconds, $remainingSeconds) * 1000)

        if ($sleepMilliseconds -gt 0)
        {
            Start-Sleep -Milliseconds $sleepMilliseconds
        }
    }
}

function Get-SqlIntegrationAgentState
{
    [CmdletBinding()]
    param
    (
        [System.String] $ServerName,
        [System.String] $InstanceName,
        [System.Management.Automation.PSCredential] $Credential,
        [System.Int32] $OperationTimeoutSeconds
    )

    $query = @'
DECLARE @IsStarting int = NULL;
EXECUTE master.dbo.xp_sqlagent_is_starting @IsStarting OUTPUT;
SELECT [status] AS ServiceStatus, @IsStarting AS IsStarting
FROM sys.dm_server_services
WHERE LOWER([filename]) LIKE N'%sqlagent%';
'@

    $serverObject = Connect-SqlDscDatabaseEngine -ServerName $ServerName -InstanceName $InstanceName `
        -Credential $Credential -LoginType 'WindowsUser' -StatementTimeout $OperationTimeoutSeconds -ErrorAction 'Stop' -Verbose:$false

    $result = Invoke-SqlDscQuery -ServerObject $serverObject -DatabaseName 'master' -Query $query `
        -StatementTimeout $OperationTimeoutSeconds -PassThru -Force -ErrorAction 'Stop' -Verbose:$false

    if ($null -eq $result -or $result.Tables.Count -ne 1 -or $result.Tables[0].Rows.Count -ne 1)
    {
        throw [System.InvalidOperationException]::new(
            ('Invalid SQL Agent state result for "{0}\{1}": expected one current Agent service row.' -f $ServerName, $InstanceName)
        )
    }

    return [PSCustomObject] @{
        ServiceStatus = $result.Tables[0].Rows[0].ServiceStatus
        IsStarting    = $result.Tables[0].Rows[0].IsStarting
    }
}

function Wait-SqlIntegrationAgent
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String] $ServerName,

        [Parameter(Mandatory = $true)]
        [System.String] $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential] $Credential,

        [ValidateRange(2, 3600)]
        [System.Double] $TimeoutSeconds = 120,

        [ValidateRange(0.001, 60)]
        [System.Double] $PollIntervalSeconds = 2
    )

    $startedAt = Get-IntegrationReadinessTime
    $lastObservation = 'No Agent state observation completed.'

    while ($true)
    {
        $remainingSeconds = $TimeoutSeconds - ((Get-IntegrationReadinessTime) - $startedAt)

        # Reserve at least one second each for connection and query execution.
        if ($remainingSeconds -lt 2)
        {
            throw [System.TimeoutException]::new(
                ('Timed out waiting for SQL Agent on "{0}\{1}" within a {2}-second polling budget. {3}' -f $ServerName, $InstanceName, $TimeoutSeconds, $lastObservation)
            )
        }

        $operationTimeout = [System.Int32] [System.Math]::Floor([System.Math]::Min(5, $remainingSeconds / 2))
        $states = @(Get-SqlIntegrationAgentState -ServerName $ServerName -InstanceName $InstanceName `
            -Credential $Credential -OperationTimeoutSeconds $operationTimeout -ErrorAction 'Stop')

        if ($states.Count -ne 1 -or $states[0].ServiceStatus -notin @(1, 2, 3, 4, 5, 6, 7) -or $states[0].IsStarting -notin @(0, 1))
        {
            throw [System.InvalidOperationException]::new(
                ('Invalid SQL Agent state for "{0}\{1}".' -f $ServerName, $InstanceName)
            )
        }

        $state = $states[0]

        # A Running service can still be initializing; a stopped Agent can return flag 0.
        if ($state.ServiceStatus -eq 4 -and $state.IsStarting -eq 0)
        {
            return
        }

        $lastObservation = 'Agent service status={0}; starting flag={1}.' -f $state.ServiceStatus, $state.IsStarting
        Write-Verbose -Message $lastObservation

        $remainingSeconds = $TimeoutSeconds - ((Get-IntegrationReadinessTime) - $startedAt)
        $sleepMilliseconds = [System.Math]::Floor([System.Math]::Min($PollIntervalSeconds, [System.Math]::Max(0, $remainingSeconds)) * 1000)

        if ($sleepMilliseconds -gt 0)
        {
            Start-Sleep -Milliseconds $sleepMilliseconds
        }
    }
}

Export-ModuleMember -Function @('Wait-SqlIntegrationMediaVolume', 'Wait-SqlIntegrationAgent')
