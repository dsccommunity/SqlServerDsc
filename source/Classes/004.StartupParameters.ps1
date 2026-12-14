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
        Write-Debug -Message (
            $script:localizedData.StartupParameters_DebugParsingStartupParameters -f 'StartupParameters.Parse()', $InstanceStartupParameters
        )

        $startupParameters = [StartupParameters]::new()

        $startupParameterValues = $InstanceStartupParameters -split ';'

        # BEGIN TEMPORARY SQL STARTUP LOG PATH TRACE: exact input to Parse.
        if ($env:SQLSERVERDSC_TRACE_STARTUP_LOG_PATH -ceq '1')
        {
            [StartupParameters]::WriteLogPathTrace('Parse input (-l)', ($startupParameterValues -cmatch '^-l'))
        }
        # END TEMPORARY SQL STARTUP LOG PATH TRACE

        # BEGIN TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.
        if ($env:SQLSERVERDSC_TRACE_STARTUP_FAIL_FAST -ceq '1')
        {
            [StartupParameters]::StopOnReplayCorruption(
                'Parse input', ($startupParameterValues -cmatch '^-l'), $null
            )
        }
        # END TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.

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

        # BEGIN TEMPORARY SQL STARTUP LOG PATH TRACE: value returned by Parse.
        if ($env:SQLSERVERDSC_TRACE_STARTUP_LOG_PATH -ceq '1')
        {
            [StartupParameters]::WriteLogPathTrace('Parse result (LogFilePath)', $startupParameters.LogFilePath)
        }
        # END TEMPORARY SQL STARTUP LOG PATH TRACE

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

        # BEGIN TEMPORARY SQL STARTUP LOG PATH TRACE: serialized -l before SMO assignment.
        if ($env:SQLSERVERDSC_TRACE_STARTUP_LOG_PATH -ceq '1')
        {
            [StartupParameters]::WriteLogPathTrace('ToString output (-l)', ($startupParametersValues -cmatch '^-l'))
        }
        # END TEMPORARY SQL STARTUP LOG PATH TRACE

        return $startupParametersValues -join ';'
    }

    # BEGIN TEMPORARY SQL STARTUP LOG PATH TRACE: remove this helper and the three calls after diagnosis.
    # Log only log-path code units, not the full startup string or any other arguments.
    hidden static [void] WriteLogPathTrace([System.String] $Checkpoint, [System.String[]] $Values)
    {
        $caller = Get-PSCallStack |
            Where-Object -FilterScript { $_.Command -match '^(Get|Set)-SqlDscStartupParameter' } |
            Select-Object -First 1 -ExpandProperty Command

        if (-not $caller)
        {
            $caller = 'other caller'
        }

        if (-not $Values)
        {
            Write-Verbose -Message ('Startup log path trace: {0} / {1}: no log path.' -f $caller, $Checkpoint) -Verbose
            return
        }

        foreach ($value in $Values)
        {
            $codeUnits = ($value.ToCharArray() | ForEach-Object -Process { 'U+{0:X4}' -f [System.Int32] $_ }) -join ' '
            Write-Verbose -Message ('Startup log path trace: {0} / {1} ({2} code units): {3}' -f $caller, $Checkpoint, $value.Length, $codeUnits) -Verbose
        }
    }
    # END TEMPORARY SQL STARTUP LOG PATH TRACE

    # BEGIN TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.
    # These are read-only observations, enabled only by the focused Azure job.
    hidden static [void] WriteReplayRegistrySnapshot([string] $Checkpoint)
    {
        if (-not $script:SqlStartupReplayNativeRegistryControl)
        {
            $script:SqlStartupReplayNativeRegistryControl = $true
            [StartupParameters]::WriteReplayNativeRegistrySnapshot('initial control', @())
        }

        try
        {
            $instanceId = Get-ItemPropertyValue -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -Name 'DSCSQLTEST' -ErrorAction 'Stop'
            $key = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\Parameters' -f $instanceId
            $item = Get-ItemProperty -LiteralPath $key -ErrorAction 'Stop'
            $argsWithLogPath = $item.PSObject.Properties | Where-Object -FilterScript { $_.Name -match '^SQLArg\d+$' -and $_.Value -cmatch '^-l' }

            foreach ($argument in $argsWithLogPath)
            {
                [StartupParameters]::WriteLogPathTrace(('{0}: registry {1}' -f $Checkpoint, $argument.Name), @($argument.Value))
            }

            if (-not $argsWithLogPath)
            {
                [StartupParameters]::WriteLogPathTrace(('{0}: registry' -f $Checkpoint), @())
            }
        }
        catch
        {
            Write-Verbose -Message ('Startup log path boundary: {0}: registry read unavailable ({1}).' -f $Checkpoint, $_.Exception.GetType().Name) -Verbose
        }
    }

    hidden static [void] WriteReplayNativeRegistrySnapshot([string] $Checkpoint, [string[]] $SuspectPaths)
    {
        try
        {
            if (-not ('SqlStartupReplayRegistry' -as [type]))
            {
                Add-Type -ErrorAction 'Stop' -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

public static class SqlStartupReplayRegistry
{
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern int RegQueryValueExW(
        SafeRegistryHandle key, string name, IntPtr reserved, out uint kind,
        [Out] byte[] bytes, ref uint length);

    public static string Describe(SafeRegistryHandle key, string name, string managedValue)
    {
        uint kind, length = 0;
        int result = RegQueryValueExW(key, name, IntPtr.Zero, out kind, null, ref length);
        if (result != 0) throw new Win32Exception(result);
        if (length == 0 || length > 16384) throw new InvalidOperationException("Unexpected registry value size.");
        byte[] bytes = new byte[length];
        result = RegQueryValueExW(key, name, IntPtr.Zero, out kind, bytes, ref length);
        if (result != 0) throw new Win32Exception(result);
        return DescribeBytes(kind, bytes, length, managedValue);
    }

    public static string DescribeBytes(uint kind, byte[] bytes, uint length, string managedValue)
    {
        bool evenLength = (length % 2) == 0;
        int firstNull = -1;
        for (int i = 0; i + 1 < length; i += 2)
        {
            if (bytes[i] == 0 && bytes[i + 1] == 0)
            {
                firstNull = i;
                break;
            }
        }

        bool exact = kind == 1 && evenLength && length == 2 * (managedValue.Length + 1)
            && firstNull == length - 2;
        for (int i = 0; exact && i < managedValue.Length; i++)
        {
            exact = managedValue[i] == (bytes[2 * i] | (bytes[(2 * i) + 1] << 8));
        }

        return string.Format("type={0}; bytes={1}; firstNullOffset={2}; exactManagedValuePlusNul={3}",
            kind, length, firstNull, exact);
    }
}
'@
            }

            $instanceId = Get-ItemPropertyValue -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -Name 'DSCSQLTEST' -ErrorAction 'Stop'
            $subKey = 'SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\Parameters' -f $instanceId
            $nativeType = 'SqlStartupReplayRegistry' -as [System.Type]
            $hive = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
            try
            {
                $key = $hive.OpenSubKey($subKey, $false)
                if ($null -eq $key)
                {
                    throw 'SQL Server Parameters key is missing.'
                }

                try
                {
                    $logNames = @()
                    $errorPaths = @()
                    foreach ($name in $key.GetValueNames())
                    {
                        if ($name -notmatch '^SQLArg\d+$')
                        {
                            continue
                        }

                        $value = $key.GetValue($name, $null, 'DoNotExpandEnvironmentNames')
                        if ($value -is [string] -and $value.StartsWith('-l', 'Ordinal'))
                        {
                            $logNames += $name
                            $summary = $nativeType::Describe($key.Handle, $name, $value)
                            Write-Verbose -Message ('Startup native registry: {0}; {1}; {2}.' -f $Checkpoint, $name, $summary) -Verbose
                        }
                        elseif ($value -is [string] -and $value.StartsWith('-e', 'Ordinal'))
                        {
                            $errorPaths += $value.Substring(2)
                        }
                    }

                    if ($logNames.Count -ne 1 -or $errorPaths.Count -ne 1)
                    {
                        throw ('Expected one -l and one -e value; found {0} and {1}.' -f $logNames.Count, $errorPaths.Count)
                    }

                    foreach ($suspect in $SuspectPaths)
                    {
                        $badSuffix = [regex]::Match($suspect, '(?i)\.ldf(.+)$')
                        if ($badSuffix.Success)
                        {
                            $bytes = [System.Text.Encoding]::Unicode.GetBytes($badSuffix.Groups[1].Value)
                            $candidate = [System.Text.Encoding]::ASCII.GetString($bytes).TrimEnd([char] 0)
                            $matchesErrorLog = $candidate.Length -gt 0 -and
                                -not ($bytes | Where-Object -FilterScript { $_ -gt 127 }) -and
                                $errorPaths[0].IndexOf($candidate, [System.StringComparison]::Ordinal) -ge 0
                            Write-Verbose -Message ('Startup native registry: extra UTF-16 bytes match an ASCII fragment of -e: {0}.' -f $matchesErrorLog) -Verbose
                        }
                    }
                }
                finally
                {
                    $key.Dispose()
                }
            }
            finally
            {
                $hive.Dispose()
            }
        }
        catch
        {
            Write-Verbose -Message ('Startup native registry: {0}; unavailable ({1}).' -f $Checkpoint, $_.Exception.GetType().Name) -Verbose
        }
    }

    hidden static [System.String[]] ReadReplayProviderLogPaths([System.Object] $ReadingService)
    {
        if ($null -eq $ReadingService)
        {
            throw 'No SMO reading service is available for namespace verification.'
        }

        $flags = [System.Reflection.BindingFlags] 'Instance, Public, NonPublic, DeclaredOnly'
        $type = $ReadingService.GetType()
        $getManagedComputer = $null
        while ($type -and -not $getManagedComputer)
        {
            $getManagedComputer = $type.GetMethod('GetManagedComputer', $flags)
            $type = $type.BaseType
        }

        if (-not $getManagedComputer)
        {
            throw 'Could not identify the provider namespace used by SMO.'
        }

        $computer = $getManagedComputer.Invoke($ReadingService, $null)
        $type = $computer.GetType()
        $scopeProperty = $null
        while ($type -and -not $scopeProperty)
        {
            $scopeProperty = $type.GetProperty('ManagementScope', $flags)
            $type = $type.BaseType
        }

        if (-not $scopeProperty)
        {
            throw 'Could not read the provider namespace used by SMO.'
        }

        $scope = $scopeProperty.GetValue($computer, $null)
        if ($null -eq $scope)
        {
            throw 'No provider scope is available on the SMO reader.'
        }

        Write-Verbose -Message (
            'Startup log path boundary: direct WMI namespace {0}; SMO assembly {1}.' -f
            $scope.Path.NamespacePath, $ReadingService.GetType().Assembly.FullName
        ) -Verbose

        $query = [System.Management.ObjectQuery]::new("SELECT PropertyStrValue FROM SqlServiceAdvancedProperty WHERE PropertyName = 'STARTUPPARAMETERS' AND ServiceName = 'MSSQL`$DSCSQLTEST' AND SqlServiceType = 1")
        $searcher = [System.Management.ManagementObjectSearcher]::new($scope, $query)
        try
        {
            $rows = $searcher.Get()
            try
            {
                $rowCount = 0
                $values = @(
                    foreach ($row in $rows)
                    {
                        $rowCount++
                        ([System.String] $row['PropertyStrValue'] -split ';') -cmatch '^-l'
                    }
                )

                if ($rowCount -ne 1 -or $values.Count -ne 1)
                {
                    throw ('Expected one WMI row and one -l argument; received {0} rows and {1} arguments.' -f
                        $rowCount, $values.Count)
                }

                return $values
            }
            finally
            {
                $rows.Dispose()
            }
        }
        finally
        {
            $searcher.Dispose()
        }
    }

    hidden static [void] CheckReplayRead(
        [System.String] $Checkpoint,
        [System.String] $RawValue,
        [System.Object] $ReadingService
    )
    {
        [StartupParameters]::StopOnReplayCorruption(
            $Checkpoint, (($RawValue -split ';') -cmatch '^-l'), $ReadingService
        )
    }

    hidden static [void] StopOnReplayCorruption(
        [System.String] $Checkpoint,
        [System.String[]] $LogPathArguments,
        [System.Object] $ReadingService
    )
    {
        if ($env:SQLSERVERDSC_TRACE_STARTUP_FAIL_FAST -cne '1' -or
            -not ($LogPathArguments -match '^\-l[A-Z]:\\(?:.*\\)?MSSQL\d+\.DSCSQLTEST\\.*\.ldf.+$'))
        {
            return
        }

        # The input was already captured by the original SMO read. Do not retry
        # that read before recording the observation or use the cached object as readback.
        $script:SqlStartupReplayCorruptionCaught = $true
        [StartupParameters]::WriteLogPathTrace(
            ('first corrupt SMO input (-l): {0}' -f $Checkpoint), $LogPathArguments
        )
        [StartupParameters]::WriteReplayRegistrySnapshot('at corrupt SMO read')

        $directWmiPaths = @()
        try
        {
            $directWmiPaths = [StartupParameters]::ReadReplayProviderLogPaths($ReadingService)
            [StartupParameters]::WriteLogPathTrace('direct WMI (-l), separate read', $directWmiPaths)
        }
        catch
        {
            Write-Verbose -Message (
                'Startup log path boundary: direct WMI read unavailable ({0}): {1}' -f
                $_.Exception.GetType().Name, $_.Exception.Message
            ) -Verbose
        }

        [StartupParameters]::WriteReplayNativeRegistrySnapshot('after first corrupt read', ($LogPathArguments + $directWmiPaths))

        try
        {
            $windowsVersion = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
            $revision = Get-ItemPropertyValue -LiteralPath $windowsVersion -Name 'UBR' -ErrorAction 'SilentlyContinue'
            Write-Verbose -Message (
                'Startup log path boundary: Windows {0}; UBR {1}; PowerShell {2} {3}; .NET {4}; runner image {5} {6}.' -f
                [System.Environment]::OSVersion.Version, $revision, $global:PSVersionTable.PSEdition,
                $global:PSVersionTable.PSVersion, [System.Environment]::Version, $env:ImageOS, $env:ImageVersion
            ) -Verbose

            $serviceType = 'Microsoft.SqlServer.Management.Smo.Wmi.Service' -as [System.Type]
            if ($serviceType)
            {
                $assembly = $serviceType.Assembly
                $fileVersion = $assembly.GetCustomAttributes([System.Reflection.AssemblyFileVersionAttribute], $false) |
                    Select-Object -First 1 -ExpandProperty Version
                Write-Verbose -Message (
                    'Startup log path boundary: SMO/WMI {0}; file version {1}.' -f $assembly.FullName, $fileVersion
                ) -Verbose
            }

            $instanceNames = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL'
            $instanceId = Get-ItemPropertyValue -LiteralPath $instanceNames -Name 'DSCSQLTEST' -ErrorAction 'SilentlyContinue'
            if ($instanceId)
            {
                $setupKey = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\Setup' -f $instanceId
                $patchLevel = Get-ItemPropertyValue -LiteralPath $setupKey -Name 'PatchLevel' -ErrorAction 'SilentlyContinue'
                Write-Verbose -Message ('Startup log path boundary: SQL Server Setup PatchLevel {0}.' -f $patchLevel) -Verbose
            }
        }
        catch
        {
            Write-Verbose -Message (
                'Startup log path boundary: version read unavailable ({0}).' -f $_.Exception.GetType().Name
            ) -Verbose
        }

        try
        {
            $freshService = Get-SqlDscManagedComputerService -InstanceName 'DSCSQLTEST' -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
            if (-not $freshService)
            {
                throw 'The fresh SMO lookup did not return DSCSQLTEST.'
            }

            $freshPaths = ([string] $freshService.StartupParameters -split ';') -cmatch '^-l'
            [StartupParameters]::WriteLogPathTrace('fresh SMO (-l), separate read', $freshPaths)
        }
        catch
        {
            Write-Verbose -Message ('Startup log path boundary: fresh SMO read unavailable ({0}).' -f $_.Exception.GetType().Name) -Verbose
        }

        throw [System.InvalidOperationException]::new('SQLSTARTUPPATHCORRUPT: DSCSQLTEST returned extra characters after .ldf in its startup log path. See the preceding registry, WMI and SMO snapshots.')
    }
    # END TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.
}
