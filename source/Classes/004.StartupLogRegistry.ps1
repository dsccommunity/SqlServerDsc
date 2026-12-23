<#
    .SYNOPSIS
        Checks the Database Engine startup log argument in the registry.

    .DESCRIPTION
        Locates the log argument by its -l prefix. The SQLArg number can
        change when SQL Server writes the startup parameters.

    .EXAMPLE
        $registry = Get-StartupLogRegistry -ServiceObject $serviceObject
        $argument = $registry.Read()
        $registry.Dispose()

        Gets the stored log argument and its null terminator status.
#>
class StartupLogRegistry : System.IDisposable
{
    hidden [Microsoft.Win32.RegistryKey] $Hive
    hidden [System.String] $Path

    StartupLogRegistry([Microsoft.Win32.RegistryKey] $RegistryHive, [System.String] $InstanceName)
    {
        $this.Hive = $RegistryHive
        $root = 'SOFTWARE\Microsoft\Microsoft SQL Server'
        $instances = $null
        $instanceId = $null

        try
        {
            $instances = $this.Hive.OpenSubKey("$root\Instance Names\SQL")

            if ($instances)
            {
                $instanceId = $instances.GetValue($InstanceName)
            }
        }
        catch
        {
            New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
        }
        finally
        {
            if ($instances)
            {
                $instances.Dispose()
            }
        }

        if (-not $instanceId -or $instanceId.Contains('\'))
        {
            New-InvalidDataException -ErrorId 'SLR0001' -Message $script:localizedData.StartupLogRegistry_InstanceMissing
        }

        $this.Path = "$root\$instanceId\MSSQLServer\Parameters"

        # Check access while the caller can still handle an unavailable remote registry.
        # Read() validates the arguments after the reader has been created.
        $parameters = $this.OpenParameters($false)
        $parameters.Dispose()
    }

    hidden [Microsoft.Win32.RegistryKey] OpenParameters([System.Boolean] $Writable)
    {
        $key = $null

        try
        {
            $key = $this.Hive.OpenSubKey($this.Path, $Writable)
        }
        catch
        {
            New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
        }

        if ($null -eq $key)
        {
            New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable
        }

        return $key
    }

    [void] Dispose()
    {
        $this.Hive.Dispose()
    }

    hidden static [System.Type] GetNativeMethods()
    {
        # A PowerShell registry string hides a missing terminator. Read the stored byte count (#2531).
        if (-not ('SqlServerDsc.StartupRegistryNative' -as [System.Type]))
        {
            try
            {
                Add-Type -Namespace SqlServerDsc -Name StartupRegistryNative -ErrorAction 'Stop' -MemberDefinition @'
    [System.Runtime.InteropServices.DllImport("advapi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode,
        ExactSpelling = true)]
    public static extern int RegQueryValueExW(
        Microsoft.Win32.SafeHandles.SafeRegistryHandle key, string name, IntPtr reserved, out uint kind,
        [System.Runtime.InteropServices.Out] byte[] bytes, ref uint length);
'@
            }
            catch
            {
                New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
            }
        }

        return 'SqlServerDsc.StartupRegistryNative' -as [System.Type]
    }

    hidden static [System.Collections.Hashtable] Inspect(
        [System.String] $Name, [System.UInt32] $Kind, [System.Byte[]] $Bytes, [System.Int32] $Length)
    {
        if ($Kind -ne [Microsoft.Win32.RegistryValueKind]::String -or
            $Length -lt 4 -or $Length -gt $Bytes.Length -or $Length % 2 -ne 0)
        {
            return $null
        }

        # Only decode bytes returned by Windows. The unused buffer can contain zeros.
        $encoding = [System.Text.UnicodeEncoding]::new($false, $false, $true)
        if ($encoding.GetString($Bytes, 0, 4) -cne '-l')
        {
            return $null
        }

        $terminated = $Bytes[$Length - 2] -eq 0 -and $Bytes[$Length - 1] -eq 0
        if ($terminated)
        {
            $Length -= 2
        }

        $value = $encoding.GetString($Bytes, 0, $Length)
        if ($value.Length -le 2 -or $value.Contains([System.Char] 0))
        {
            New-InvalidDataException -ErrorId 'SLR0002' -Message $script:localizedData.StartupLogRegistry_InvalidArgument
        }

        return @{
            Name       = $Name
            Value      = $value
            Terminated = $terminated
        }
    }

    hidden [System.Collections.Hashtable] QueryValue(
        [Microsoft.Win32.RegistryKey] $Key, [System.String] $Name, [System.Byte[]] $Buffer)
    {
        $native = [StartupLogRegistry]::GetNativeMethods()
        [System.UInt32] $length = $Buffer.Length
        [System.UInt32] $kind = 0
        $status = $null

        try
        {
            $status = $native::RegQueryValueExW(
                $Key.Handle, $Name, [System.IntPtr]::Zero, [ref] $kind, $Buffer, [ref] $length
            )
        }
        catch
        {
            New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
        }

        if ($status -ne 0)
        {
            $message = $script:localizedData.StartupLogRegistry_ReadFailed -f $Name, $status
            New-InvalidOperationException -Message $message
        }

        return @{
            Kind   = $kind
            Length = $length
        }
    }

    hidden [System.Collections.Hashtable] Read([Microsoft.Win32.RegistryKey] $Key)
    {
        $buffer = [System.Byte[]]::new(65536)
        $result = $null
        $names = $null

        try
        {
            $names = $Key.GetValueNames() -match '^SQLArg[0-9]+$'
        }
        catch
        {
            New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
        }

        foreach ($name in $names)
        {
            $value = $this.QueryValue($Key, $name, $buffer)
            $argument = [StartupLogRegistry]::Inspect($name, $value.Kind, $buffer, $value.Length)
            if ($argument)
            {
                if ($result)
                {
                    New-InvalidDataException -ErrorId 'SLR0002' -Message $script:localizedData.StartupLogRegistry_InvalidArgument
                }

                $result = $argument
            }
        }

        if (-not $result)
        {
            New-InvalidDataException -ErrorId 'SLR0002' -Message $script:localizedData.StartupLogRegistry_InvalidArgument
        }

        return $result
    }

    [System.Collections.Hashtable] Read()
    {
        $key = $this.OpenParameters($false)
        try
        {
            return $this.Read($key)
        }
        finally
        {
            if ($key)
            {
                $key.Dispose()
            }
        }
    }

    [void] RestoreTerminator([System.String] $Expected)
    {
        $key = $this.OpenParameters($true)
        try
        {
            # Reject changes visible on the writable handle before the repair.
            $current = $this.Read($key)
            if (-not [System.String]::Equals($current.Value, $Expected, 'Ordinal'))
            {
                New-InvalidDataException -ErrorId 'SSDSP0004' -Message $script:localizedData.StartupParameter_Set_LogVerificationFailed
            }

            if (-not $current.Terminated)
            {
                # The read and SetValue() are separate operations. A write between them
                # can be overwritten and cannot be detected by the final read (#2531).
                try
                {
                    $key.SetValue($current.Name, $Expected, [Microsoft.Win32.RegistryValueKind]::String)
                }
                catch
                {
                    New-InvalidOperationException -Message $script:localizedData.StartupLogRegistry_ParametersUnavailable -ErrorRecord $_
                }
            }
        }
        finally
        {
            if ($key)
            {
                $key.Dispose()
            }
        }
    }
}
