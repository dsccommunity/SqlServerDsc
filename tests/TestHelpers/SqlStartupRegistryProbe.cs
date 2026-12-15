using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using Microsoft.Win32;
using Microsoft.Win32.SafeHandles;

// Loaded only in the diagnostic job for PR #2522 and in the probe unit tests.
public sealed class SqlStartupRegistryProbe
{
    private const string Root = @"SOFTWARE\Microsoft\Microsoft SQL Server\";
    private const string LogName = "SQLArg2";
    private readonly string path;

    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern int RegQueryValueExW(
        SafeRegistryHandle key, string name, IntPtr reserved, out uint kind,
        [Out] byte[] bytes, ref uint length);

    public SqlStartupRegistryProbe()
    {
        using (var hive = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry64))
        using (var instances = hive.OpenSubKey(Root + @"Instance Names\SQL"))
        {
            string id = instances == null ? null : instances.GetValue("DSCSQLTEST") as string;
            if (string.IsNullOrEmpty(id) || !Regex.IsMatch(id, @"^MSSQL[0-9]+\.DSCSQLTEST\z", RegexOptions.IgnoreCase))
                throw new InvalidOperationException();
            path = Root + id + @"\MSSQLServer\Parameters";
        }
    }

    public sealed class Snapshot
    {
        private readonly byte[] data;
        public string Name { get; private set; }
        public int ByteCount { get; private set; }
        public bool Terminated { get; private set; }
        public bool IsLogArgument { get; private set; }

        internal Snapshot(string name, uint kind, byte[] bytes, int length)
        {
            if (kind != 1 || length < 2 || length > bytes.Length || length % 2 != 0)
                throw new InvalidOperationException();

            Name = name;
            ByteCount = length;
            Terminated = bytes[length - 2] == 0 && bytes[length - 1] == 0;
            IsLogArgument = length >= 6 && bytes[0] == '-' && bytes[1] == 0 && bytes[2] == 'l' && bytes[3] == 0;
            data = new byte[length];
            Array.Copy(bytes, data, length);
        }

        // Compare only the returned UTF-16LE code units. Never expose the stored text.
        public bool Matches(string expected)
        {
            if (string.IsNullOrEmpty(expected) || expected.Length != ByteCount / 2 - (Terminated ? 1 : 0))
                return false;
            for (int i = 0; i < expected.Length; i++)
            {
                if (char.IsControl(expected[i]) || expected[i] != (data[2 * i] | data[2 * i + 1] << 8))
                    return false;
            }
            return true;
        }

        public bool CanRepair(string expected)
        {
            return string.Equals(Name, LogName, StringComparison.OrdinalIgnoreCase) && IsLogArgument &&
                !Terminated && Matches(expected) && expected.EndsWith(".ldf", StringComparison.OrdinalIgnoreCase);
        }
    }

    public static Snapshot Inspect(string name, uint kind, byte[] bytes, int length)
    {
        return new Snapshot(name, kind, bytes, length);
    }

    private static Snapshot ReadValue(RegistryKey key, string name)
    {
        byte[] bytes = new byte[16384];
        uint kind, length = (uint)bytes.Length;
        int result = RegQueryValueExW(key.Handle, name, IntPtr.Zero, out kind, bytes, ref length);
        if (result != 0) throw new Win32Exception(result);
        return Inspect(name, kind, bytes, checked((int)length));
    }

    public Snapshot[] Read(bool allArguments)
    {
        using (var hive = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry64))
        using (var key = hive.OpenSubKey(path))
        {
            if (key == null) throw new InvalidOperationException();
            if (!allArguments) return new[] { ReadValue(key, LogName) };

            var snapshots = new List<Snapshot>();
            foreach (string name in key.GetValueNames())
            {
                if (Regex.IsMatch(name, @"^SQLArg[0-9]+\z", RegexOptions.IgnoreCase))
                    snapshots.Add(ReadValue(key, name));
            }
            return snapshots.ToArray();
        }
    }

    public bool TryRepair(string expected)
    {
        using (var hive = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry64))
        using (var key = hive.OpenSubKey(path, true))
        {
            // Recheck the value on the writable handle. Do not retry if it changed.
            if (key == null || !ReadValue(key, LogName).CanRepair(expected)) return false;
            key.SetValue(LogName, expected, RegistryValueKind.String);
            return true;
        }
    }
}
