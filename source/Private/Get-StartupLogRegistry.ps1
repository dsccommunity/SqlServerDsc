<#
    .SYNOPSIS
        Gets the registry reader for a Database Engine service.

    .DESCRIPTION
        Opens the 64-bit registry on the computer that owns the SMO service.

    .PARAMETER ServiceObject
        Specifies the Database Engine service to check.

    .EXAMPLE
        $registry = Get-StartupLogRegistry -ServiceObject $serviceObject
        if ($null -ne $registry)
        {
            try
            {
                $argument = $registry.Read()
            }
            finally
            {
                $registry.Dispose()
            }
        }

        Reads the startup log argument and closes the registry handle even if the read fails.

    .INPUTS
        None.

    .OUTPUTS
        `StartupLogRegistry`

        Returns the reader if the target registry is available.

    .NOTES
        The returned reader owns the registry handle.
        The caller must call `Dispose()` on the reader in a `finally` block.
#>
function Get-StartupLogRegistry
{
    [CmdletBinding()]
    [OutputType('StartupLogRegistry')]
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Wmi.Service]
        $ServiceObject
    )

    $computer = $ServiceObject.Parent
    $serverName = $computer.Name
    $instanceName = $ServiceObject.Name -replace '^MSSQL\$'
    $isLocal = $serverName -in @([System.Environment]::MachineName, 'localhost', '.', '(local)')

    # Remote Registry uses the caller's credentials. Never substitute them for explicit SMO credentials.
    if (-not $serverName -or (-not $isLocal -and $computer.ConnectionSettings.Username))
    {
        Write-Warning -Message ($script:localizedData.StartupParameter_RegistryUnavailable -f $serverName)
        return
    }

    $hive = $null
    try
    {
        if ($isLocal)
        {
            $hive = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
        }
        else
        {
            $hive = [Microsoft.Win32.RegistryKey]::OpenRemoteBaseKey('LocalMachine', $serverName, 'Registry64')
        }

        return [StartupLogRegistry]::new($hive, $instanceName)
    }
    catch
    {
        if ($hive)
        {
            $hive.Dispose()
        }

        # Only an unavailable remote registry permits an update without verification.
        if (-not $isLocal -and -not $hive -and
            $_.Exception.GetBaseException() -is [System.IO.IOException])
        {
            Write-Warning -Message ($script:localizedData.StartupParameter_RegistryUnavailable -f $serverName)
            return
        }

        $message = $script:localizedData.StartupParameter_RegistryOpenFailed -f $instanceName, $serverName
        $exception = New-Exception -Message $message -ErrorRecord $_
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSLR0001' -ErrorCategory 'OpenError' -TargetObject $ServiceObject
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }
}
