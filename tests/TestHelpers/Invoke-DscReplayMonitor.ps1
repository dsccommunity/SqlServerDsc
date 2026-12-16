<#
    .SYNOPSIS
        Captures registry failures for SqlRSSetup and SqlRS on a hosted agent.

    .DESCRIPTION
        Start Process Monitor before Apply. Stop it after Test. Export only failed
        captures and keep raw data in the agent temporary directory.

    .PARAMETER Action
        Prepare the signed binary, start a capture, or finish a capture.

    .PARAMETER Failed
        Inspect a failed operation for registry operations that returned KEY DELETED.

    .EXAMPLE
        ./tests/TestHelpers/Invoke-DscReplayMonitor.ps1 -Action Prepare

    .EXAMPLE
        ./tests/TestHelpers/Invoke-DscReplayMonitor.ps1 -Action Start

    .EXAMPLE
        ./tests/TestHelpers/Invoke-DscReplayMonitor.ps1 -Action Stop -Failed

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
    [ValidateSet('Prepare', 'Start', 'Stop')]
    [System.String]
    $Action,

    [Parameter()]
    [System.Management.Automation.SwitchParameter]
    $Failed
)

if (-not $env:AGENT_TEMPDIRECTORY -or -not $env:DSC_REPLAY_DELAY_SECONDS)
{
    return
}

$ErrorActionPreference = 'Stop'
$root = Join-Path -Path $env:AGENT_TEMPDIRECTORY -ChildPath 'DscReplay'
$monitor = Join-Path -Path $root -ChildPath 'Procmon64.exe'
$trace = Join-Path -Path $root -ChildPath 'SqlRS.pml'
$csv = Join-Path -Path $root -ChildPath 'SqlRS.csv'

try
{
    if ($Action -eq 'Prepare')
    {
        $null = New-Item -Path $root -ItemType Directory -Force
        $archive = Join-Path -Path $root -ChildPath 'ProcessMonitor.zip'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri 'https://download.sysinternals.com/files/ProcessMonitor.zip' -UseBasicParsing -OutFile $archive -TimeoutSec 30
        $hash = Get-FileHash -LiteralPath $archive -Algorithm SHA256
        if ($hash.Hash -ne 'f4156a80f127f65d40decdcedc7c50720f7bdbc9f81dce34e3a2f8d9737b561f')
        {
            Write-Warning -Message 'The Process Monitor archive changed. Skip capture.'
            return
        }

        Expand-Archive -LiteralPath $archive -DestinationPath $root -Force
        return
    }

    if (-not (Test-Path -LiteralPath $monitor))
    {
        return
    }

    if ($Action -eq 'Start')
    {
        $signature = Get-AuthenticodeSignature -LiteralPath $monitor
        if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'CN=Microsoft Corporation,')
        {
            Write-Warning -Message 'Skip capture because the Process Monitor signature is invalid.'
            return
        }

        if (Get-Process -Name Procmon, Procmon64 -ErrorAction SilentlyContinue)
        {
            Write-Warning -Message 'Skip capture because Process Monitor is already active.'
            return
        }

        # Cover installation and both delays without starting a process between Apply and Get.
        $arguments = '/AcceptEula /Quiet /Minimized /Runtime 300 /BackingFile "{0}"' -f $trace
        $capture = Start-Process -FilePath $monitor -ArgumentList $arguments -PassThru
        $env:DSC_REPLAY_MONITOR_PID = $capture.Id
        $ready = Start-Process -FilePath $monitor -ArgumentList '/WaitForIdle' -PassThru
        if (-not $ready.WaitForExit(10000) -or $capture.HasExited)
        {
            Write-Warning -Message 'Process Monitor did not confirm capture startup.'
        }
        else
        {
            Write-Information -InformationAction Continue -MessageData 'Process Monitor started before Apply.'
        }

        return
    }

    if (-not $env:DSC_REPLAY_MONITOR_PID)
    {
        return
    }

    $capture = Get-Process -Id $env:DSC_REPLAY_MONITOR_PID -ErrorAction SilentlyContinue
    $env:DSC_REPLAY_MONITOR_PID = $null
    if ($capture -and $capture.Path -eq $monitor)
    {
        $stop = Start-Process -FilePath $monitor -ArgumentList '/Terminate /Quiet' -PassThru
        if (-not $stop.WaitForExit(15000) -or -not $capture.WaitForExit(10000))
        {
            Write-Warning -Message 'Process Monitor did not stop in time.'
            return
        }
    }
    else
    {
        Write-Warning -Message 'Process Monitor ended before Test finished. The trace can be incomplete.'
    }

    if ($Failed -and (Test-Path -LiteralPath $trace))
    {
        $arguments = '/Quiet /OpenLog "{0}" /SaveAs "{1}"' -f $trace, $csv
        $export = Start-Process -FilePath $monitor -ArgumentList $arguments -PassThru
        if (-not $export.WaitForExit(60000) -or -not (Test-Path -LiteralPath $csv))
        {
            Write-Warning -Message 'Process Monitor could not export the trace in time.'
            return
        }

        # Do not publish PML, CSV, value data, arbitrary key names, or command lines.
        $matchesFound = 0
        $lines = [System.IO.File]::ReadLines($csv)
        $header = $true
        foreach ($line in $lines)
        {
            if ($header)
            {
                $columns = $line
                $header = $false
                continue
            }

            if (-not $line.Contains('"KEY DELETED"'))
            {
                continue
            }

            $row = @($columns, $line) | ConvertFrom-Csv
            if ($row.Result -eq 'KEY DELETED' -and $row.Operation -match '^Reg[A-Za-z]+$' -and
                $row.PID -match '^\d+$' -and $row.'Process Name' -match '^[\w.-]+\.exe$')
            {
                $path = $row.Path -replace 'S-1-5-[0-9-]+', '<SID>'
                $safePath = foreach ($part in ($path -split '\\'))
                {
                    if ($part -match '^(HK[A-Z]+|<SID>(_Classes)?|Software|Classes|Microsoft|Windows( NT)?|CurrentVersion|WinRM|WSMAN|PowerShell|Environment|Volatile Environment|System|ControlSet\d+|CurrentControlSet|Services|CLSID)$')
                    {
                        $part
                    }
                    else
                    {
                        '*'
                    }
                }

                $time = if ($row.'Time of Day' -match '^[0-9:. APM]+$') { $row.'Time of Day' } else { 'unknown' }
                $matchesFound++
                Write-Information -InformationAction Continue -MessageData (
                    '[WINRM-CIM][KEY DELETED] pid={0} process={1} operation={2} path={3} time={4}' -f
                    $row.PID, $row.'Process Name', $row.Operation, ($safePath -join '\'), $time
                )

                if ($matchesFound -ge 30)
                {
                    break
                }
            }
        }

        Write-Information -InformationAction Continue -MessageData "Process Monitor reported $matchesFound matching rows (limit 30)."
    }
}
catch
{
    Write-Warning -Message ('Process Monitor {0} failed. {1}' -f $Action, $_.Exception.GetType().Name)
}
finally
{
    if ($Action -eq 'Stop')
    {
        Remove-Item -LiteralPath $trace, $csv -Force -ErrorAction SilentlyContinue
    }
}
