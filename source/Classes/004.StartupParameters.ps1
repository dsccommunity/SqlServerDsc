<#
    .SYNOPSIS
        A class to handle startup parameters of a manged computer service object.

    .EXAMPLE
        $startupParameters = [StartupParameters]::Parse(((Get-SqlDscManagedComputer).Services | ? type -eq 'SqlServer').StartupParameters)
        $startupParameters | fl
        $startupParameters.ToString()

        Parses the startup parameters of the database engine default instance on the
        current node, and then outputs the resulting object. Also shows how the object
        can be turned back to a startup parameters string by calling ToString().

    .NOTES
        This class supports an array of data file paths, log file paths, and error
        log paths though currently it seems that there can only be one of each.
        This class was made with arrays in case there is an unknown edge case where
        it is possible to have more than one of those paths.
#>
class StartupParameters
{
    [System.String[]]
    $DataFilePath

    [System.String[]]
    $LogFilePath

    [System.String[]]
    $ErrorLogPath

    [System.UInt32[]]
    $TraceFlag

    [System.UInt32[]]
    $InternalTraceFlag

    StartupParameters ()
    {
    }

    static [StartupParameters] Parse([System.String] $InstanceStartupParameters)
    {
        if ($env:SQLSERVERDSC_TRACE_STARTUP_REGISTRY -cne '1')
        {
            Write-Debug -Message (
                $script:localizedData.StartupParameters_DebugParsingStartupParameters -f 'StartupParameters.Parse()', $InstanceStartupParameters
            )
        }

        $startupParameters = [StartupParameters]::new()

        $startupParameterValues = $InstanceStartupParameters -split ';'

        $startupParameters.TraceFlag = [System.UInt32[]] @(
            $startupParameterValues |
                Where-Object -FilterScript {
                    $_ -cmatch '^-T\d+'
                } |
                ForEach-Object -Process {
                    [System.UInt32] $_.TrimStart('-T')
                }
        )

        Write-Debug -Message (
            $script:localizedData.StartupParameters_DebugFoundTraceFlags -f 'StartupParameters.Parse()', ($startupParameters.TraceFlag -join ', ')
        )

        $startupParameters.DataFilePath = [System.String[]] @(
            $startupParameterValues |
                Where-Object -FilterScript {
                    $_ -cmatch '^-d'
                } |
                ForEach-Object -Process {
                    $_.TrimStart('-d')
                }
        )

        $startupParameters.LogFilePath = [System.String[]] @(
            $startupParameterValues |
                Where-Object -FilterScript {
                    $_ -cmatch '^-l'
                } |
                ForEach-Object -Process {
                    $_.TrimStart('-l')
                }
        )

        $startupParameters.ErrorLogPath = [System.String[]] @(
            $startupParameterValues |
                Where-Object -FilterScript {
                    $_ -cmatch '^-e'
                } |
                ForEach-Object -Process {
                    $_.TrimStart('-e')
                }
        )

        $startupParameters.InternalTraceFlag = [System.UInt32[]] @(
            $startupParameterValues |
                Where-Object -FilterScript {
                    $_ -cmatch '^-t\d+'
                } |
                ForEach-Object -Process {
                    [System.UInt32] $_.TrimStart('-t')
                }
        )

        return $startupParameters
    }

    [System.String] ToString()
    {
        $startupParametersValues = [System.String[]] @()

        if ($this.DataFilePath)
        {
            $startupParametersValues += $this.DataFilePath |
                ForEach-Object -Process {
                    '-d{0}' -f $_
                }
        }

        if ($this.ErrorLogPath)
        {
            $startupParametersValues += $this.ErrorLogPath |
                ForEach-Object -Process {
                    '-e{0}' -f $_
                }
        }

        if ($this.LogFilePath)
        {
            $startupParametersValues += $this.LogFilePath |
                ForEach-Object -Process {
                    '-l{0}' -f $_
                }
        }

        if ($this.TraceFlag)
        {
            $startupParametersValues += $this.TraceFlag |
                ForEach-Object -Process {
                    '-T{0}' -f $_
                }
        }

        if ($this.InternalTraceFlag)
        {
            $startupParametersValues += $this.InternalTraceFlag |
                ForEach-Object -Process {
                    '-t{0}' -f $_
                }
        }

        return $startupParametersValues -join ';'
    }

    # Temporary diagnostics for the DSCSQLTEST job in PR #2522.
    hidden static [System.Int32] $ReplayWrite = 0
    hidden static [System.Boolean] $ReplayStopped = $false
    hidden static [System.Object] $ReplayRegistry
    hidden static [System.String] $ReplayFourth

    hidden static [System.Boolean] IsReplayTarget([System.Object] $Service)
    {
        return $env:SQLSERVERDSC_TRACE_STARTUP_REGISTRY -ceq '1' -and
            $Service.Name -eq 'MSSQL$DSCSQLTEST' -and $Service.Parent.Name -eq [System.Environment]::MachineName
    }

    hidden static [void] AssertReplayInput([System.String] $Serialized)
    {
        $DebugPreference = 'Continue'
        $writeNumber = [StartupParameters]::ReplayWrite
        $hasControls = $Serialized -match '\p{Cc}'
        $message = $script:localizedData.StartupParameters_Serialized -f $writeNumber, $Serialized.Length, $hasControls
        Write-Debug -Message $message

        if ($hasControls)
        {
            New-InvalidDataException -ErrorId 'StartupParameters_Serialized' -Message $message
        }

        if ($writeNumber -eq 4)
        {
            [StartupParameters]::ReplayFourth = $Serialized
        }
        elseif ($writeNumber -eq 7)
        {
            $equal = [System.String]::Equals([StartupParameters]::ReplayFourth, $Serialized, 'Ordinal')
            [StartupParameters]::ReplayFourth = $null
            Write-Debug -Message ($script:localizedData.StartupParameters_CompareWrites -f $equal)
        }
    }

    hidden static [void] AssertReplayAssignment([System.String] $Serialized, [System.String] $Assigned)
    {
        $DebugPreference = 'Continue'
        $matchesInput = [System.String]::Equals($Serialized, $Assigned, 'Ordinal')
        $message = $script:localizedData.StartupParameters_Assignment -f [StartupParameters]::ReplayWrite, $matchesInput
        Write-Debug -Message $message

        if (-not $matchesInput)
        {
            New-InvalidDataException -ErrorId 'StartupParameters_Assignment' -Message $message
        }
    }

    hidden static [System.String] TryReplayRepair([System.String] $Expected)
    {
        $registry = [StartupParameters]::ReplayRegistry
        $status = 'SkippedChangedValue'
        try
        {
            if ($registry.TryRepair($Expected))
            {
                $status = 'Written'
            }
        }
        catch
        {
            $status = $_.Exception.GetBaseException().GetType().Name
        }

        # Read back the stored bytes even if the write threw an exception.
        try
        {
            $result = @($registry.Read($false))[0]
            $sameValue = $result.Matches($Expected)
            $verified = $status -eq 'Written' -and $result.Terminated -and $sameValue
            return $script:localizedData.StartupParameters_RepairResult -f
                $status, $result.ByteCount, $result.Terminated, $sameValue, $verified
        }
        catch
        {
            return $script:localizedData.StartupParameters_RepairReadFailed -f
                $status, $_.Exception.GetBaseException().GetType().Name
        }
    }

    hidden static [void] AssertReplayRegistry([System.String] $Checkpoint, [System.String] $Expected)
    {
        # A later read must not enable teardown writes after a failed assessment.
        $wasStopped = [StartupParameters]::ReplayStopped
        [StartupParameters]::ReplayStopped = $true
        $DebugPreference = 'Continue'
        if ($null -eq [StartupParameters]::ReplayRegistry)
        {
            $probe = 'SqlStartupRegistryProbe' -as [System.Type]
            [StartupParameters]::ReplayRegistry = $probe::new()
        }

        $allArguments = $Checkpoint -in @('BeforeAlter', 'AfterAlter')
        $logArgument = $null
        $message = $script:localizedData.StartupParameters_MissingLogArgument -f $Checkpoint
        foreach ($snapshot in [StartupParameters]::ReplayRegistry.Read($allArguments))
        {
            $summary = $script:localizedData.StartupParameters_RegistrySnapshot -f
                $snapshot.Name, [StartupParameters]::ReplayWrite, $Checkpoint, $snapshot.ByteCount, $snapshot.Terminated
            Write-Debug -Message $summary

            if ($snapshot.Name -eq 'SQLArg2' -and $snapshot.IsLogArgument)
            {
                $logArgument = $snapshot
                $message = $summary
            }
        }

        if ($null -eq $logArgument -or -not $logArgument.Terminated)
        {
            if ($Checkpoint -eq 'AfterAlter')
            {
                $repair = $script:localizedData.StartupParameters_RepairSkipped
                if ($env:SQLSERVERDSC_REPAIR_STARTUP_REGISTRY -ceq '1' -and $env:TF_BUILD -eq 'True' -and
                    $null -ne $logArgument -and $logArgument.CanRepair($Expected))
                {
                    $repair = [StartupParameters]::TryReplayRepair($Expected)
                }

                Write-Debug -Message $repair
                $message += ' ' + $repair
            }

            New-InvalidDataException -ErrorId 'StartupParameters_RegistrySnapshot' -Message $message
        }

        # This command can change trace flags only. The log argument must stay identical.
        if ($allArguments -and -not $logArgument.Matches($Expected))
        {
            $message += ' ' + $script:localizedData.StartupParameters_LogMismatch
            New-InvalidDataException -ErrorId 'StartupParameters_LogMismatch' -Message $message
        }

        # A write can only finish after its postcondition check succeeds.
        [StartupParameters]::ReplayStopped = $Checkpoint -in @('BeforeSetRead', 'BeforeAlter') -or
            ($Checkpoint -eq 'BeforeGetRead' -and $wasStopped)
    }
}
