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

    hidden static [System.Type] GetReplayRegistryType()
    {
        if (-not ('SqlStartupRegistryProbe' -as [System.Type]))
        {
            Add-Type -ErrorAction 'Stop' -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32;
using Microsoft.Win32.SafeHandles;

public sealed class SqlStartupRegistryProbe
{
    public int ByteCount { get; private set; }
    public bool Terminated { get; private set; }

    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern int RegQueryValueExW(
        SafeRegistryHandle key, string name, IntPtr reserved, out uint kind,
        [Out] byte[] bytes, ref uint length);

    public static SqlStartupRegistryProbe Read()
    {
        const string root = @"SOFTWARE\Microsoft\Microsoft SQL Server\";
        using (var hive = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry64))
        using (var instances = hive.OpenSubKey(root + @"Instance Names\SQL"))
        {
            string instanceId = instances == null ? null : instances.GetValue("DSCSQLTEST") as string;
            if (string.IsNullOrEmpty(instanceId)) throw new InvalidOperationException();
            using (var key = hive.OpenSubKey(root + instanceId + @"\MSSQLServer\Parameters"))
            {
                if (key == null) throw new InvalidOperationException();
                return Read(key.Handle);
            }
        }
    }

    private static SqlStartupRegistryProbe Read(SafeRegistryHandle key)
    {
        // Use the size returned by this read. A managed string can hide a missing terminator.
        byte[] bytes = new byte[16384];
        uint kind, length = (uint)bytes.Length;
        int result = RegQueryValueExW(key, "SQLArg2", IntPtr.Zero, out kind, bytes, ref length);
        if (result != 0) throw new Win32Exception(result);
        return Inspect(kind, bytes, checked((int)length));
    }

    public static SqlStartupRegistryProbe Inspect(uint kind, byte[] bytes, int length)
    {
        // Verify that SQLArg2 is still the UTF-16LE -l argument in this test instance.
        if (kind != 1 || length < 6 || length > bytes.Length || length % 2 != 0 ||
            bytes[0] != '-' || bytes[1] != 0 || bytes[2] != 'l' || bytes[3] != 0)
            throw new InvalidOperationException();

        return new SqlStartupRegistryProbe {
            ByteCount = length,
            Terminated = bytes[length - 2] == 0 && bytes[length - 1] == 0
        };
    }
}
'@
        }

        return 'SqlStartupRegistryProbe' -as [System.Type]
    }

    hidden static [void] AssertReplayRegistry([System.String] $Checkpoint)
    {
        # Leave the stop flag set on any failure. Pester still runs teardown.
        [StartupParameters]::ReplayStopped = $true
        $probe = [StartupParameters]::GetReplayRegistryType()
        $snapshot = $probe::Read()
        $message = $script:localizedData.StartupParameters_RegistrySnapshot -f
            [StartupParameters]::ReplayWrite, $Checkpoint, $snapshot.ByteCount, $snapshot.Terminated

        if (-not $snapshot.Terminated)
        {
            New-InvalidDataException -ErrorId 'StartupParameters_RegistrySnapshot' -Message $message
        }

        $DebugPreference = 'Continue'
        Write-Debug -Message $message
        [StartupParameters]::ReplayStopped = $false
    }
}
