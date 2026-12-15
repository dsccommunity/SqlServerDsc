<#
    .SYNOPSIS
        Waits for a mounted integration ISO to expose usable setup media.

    .DESCRIPTION
        Polls only the supplied image until a drive letter and setup.exe are
        available. Unexpected storage and access errors propagate immediately.
        The deadline bounds polling, but cannot interrupt synchronous storage calls.

    .PARAMETER DiskImage
        Image object returned by Mount-DiskImage.

    .PARAMETER TimeoutSeconds
        Polling budget, in seconds. Defaults to 60 seconds.

    .PARAMETER PollIntervalSeconds
        Delay between observations, capped to the remaining polling budget.
#>

function Get-SqlIntegrationMediaTime
{
    return [System.Diagnostics.Stopwatch]::GetTimestamp() / [System.Double] [System.Diagnostics.Stopwatch]::Frequency
}

function Wait-SqlIntegrationMediaVolume
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object] $DiskImage,

        [ValidateRange(0.001, 3600)]
        [System.Double] $TimeoutSeconds = 60,

        [ValidateRange(0.001, 60)]
        [System.Double] $PollIntervalSeconds = 2
    )

    $startedAt = Get-SqlIntegrationMediaTime
    $lastObservation = $null

    while ($true)
    {
        $volumes = @(Get-Volume -DiskImage $DiskImage -ErrorAction 'Stop')
        $driveVolumes = @($volumes | Where-Object { $_.DriveLetter -match '^[A-Za-z]$' })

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
                return [PSCustomObject] @{ DriveLetter = $driveLetter; DrivePath = $drivePath }
            }

            $observation = 'The setup.exe file is not accessible at "{0}".' -f $setupPath
        }

        if ($observation -ne $lastObservation)
        {
            Write-Verbose -Message $observation
            $lastObservation = $observation
        }

        $remainingSeconds = $TimeoutSeconds - ((Get-SqlIntegrationMediaTime) - $startedAt)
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

Export-ModuleMember -Function Wait-SqlIntegrationMediaVolume
