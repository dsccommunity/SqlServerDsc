<#
    .SYNOPSIS
        Set the Database Mail logging level for a SQL Server instance.

    .DESCRIPTION
        Select which Database Mail events SQL Server records for all profiles.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - The SQL Server connection account must be able to
          read Database Mail configuration in _msdb_. To change it, the account
          needs membership in _db_owner_ in _msdb_ or an existing `CONTROL SERVER` grant.

        ## Select a logging level

        Use `Verbose` to investigate mail delivery. Return to `Extended`
        after troubleshooting to reduce the number of log entries.

        ## Export settings with DSC v3

        Use `dsc resource export` to read the logging level on each local
        Database Engine instance. Supply **InstanceName** to select one instance.
        Omit unused keys. Blank keys and unsupported filters cause an error.
        Export never returns credentials, sign-in names or passwords.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlDatabaseMailConfiguration).

    .PARAMETER LoggingLevel
        Specify `Normal` for errors, `Extended` for errors, warnings and information,
        or `Verbose` for all messages. You must supply this property.

    .PARAMETER InstanceName
        Specify the SQL Server instance name. Use `MSSQLSERVER` for the
        default instance. You must supply this property.

    .PARAMETER ServerName
        Specify the host of the SQL Server instance. Omit this property
        to connect to the target node.

    .PARAMETER Credential
        Supply the credential for the SQL Server connection. Omit this
        property to use the account that runs the configuration.

    .PARAMETER Protocol
        Use `tcp` for TCP/IP, `np` for named pipes or `lpc` for shared memory.
        Omit this property to use the client protocol order. Specify `tcp`
        if you set **Port**.

    .PARAMETER Port
        Specify the TCP port for the SQL Server connection with **Protocol**
        set to `tcp`. Omit this property to use the default connection settings.

    .PARAMETER Reasons
        Read the reasons for differences between the desired and current state.

    .EXAMPLE
        SqlDatabaseMailConfiguration MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            LoggingLevel = 'Extended'
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlDatabaseMailConfiguration : SqlResourceBase
{
    [DscProperty(Mandatory)]
    [ValidateSet('Normal', 'Extended', 'Verbose')]
    [System.String]
    $LoggingLevel

    SqlDatabaseMailConfiguration () : base ()
    {
        # Use the connection exclusions from SqlResourceBase.
    }

    static [SqlDatabaseMailConfiguration[]] Export()
    {
        return [SqlDatabaseMailConfiguration]::new().ExportInstances($null)
    }

    static [SqlDatabaseMailConfiguration[]] Export([SqlDatabaseMailConfiguration] $filteringInstance)
    {
        return [SqlDatabaseMailConfiguration]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        return @(@{
            LoggingLevel = Get-SqlDscMailConfiguration -ServerObject $server -ErrorAction 'Stop'
        })
    }

    [SqlDatabaseMailConfiguration] Get()
    {
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        return ([ResourceBase] $this).Test()
    }

    [void] Set()
    {
        ([ResourceBase] $this).Set()
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $server = $this.GetServerObject()
        $state = @{
            ServerName   = $this.ServerName
            InstanceName = $properties.InstanceName
        }

        try
        {
            $state.LoggingLevel = Get-SqlDscMailConfiguration -ServerObject $server -ErrorAction 'Stop'
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ReadFailed -f $this.InstanceName) -ErrorRecord $_
        }

        return $state
    }

    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        try
        {
            $server = $this.GetServerObject()
            Set-SqlDscMailConfiguration -ServerObject $server -LoggingLevel $properties.LoggingLevel -Force -ErrorAction 'Stop'
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }
    }
}
