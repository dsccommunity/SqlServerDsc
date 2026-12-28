<#
    .SYNOPSIS
        Manage one account link in a Database Mail profile.

    .DESCRIPTION
        Add an account to a profile, change its failover order or remove only
        the link. Other accounts in the profile keep their sequence numbers.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - The SQL Server connection account must be able to
          read accounts, profiles and their links and change profile account links in _msdb_.

        ## Set the failover order

        Create both objects first. Use **DependsOn** if the same configuration
        creates them. Assign the lowest sequence number to the first account
        that Database Mail should try.

        ## Export settings with DSC v3

        Use `dsc resource export` to read profile links on each local
        Database Engine instance. Supply **InstanceName** to select one instance.
        Filter by **ProfileName**, **AccountName** or both.
        Omit unused keys. Blank keys and unsupported filters cause an error.
        Export never returns credentials, sign-in names or passwords.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlDatabaseMailProfileAccount).

    .PARAMETER ProfileName
        Specify the Database Mail profile name. You must supply this property.

    .PARAMETER AccountName
        Specify the Database Mail account name. You must supply this property.

    .PARAMETER Ensure
        Use `Present` to configure the link or `Absent` to remove it.
        The default is `Present`.

    .PARAMETER SequenceNumber
        Specify the position from 0 through 2147483647. If you omit it, DSC
        uses 1 for a new link and keeps the position of an existing link.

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
        SqlDatabaseMailProfileAccount MailSettings
        {
            InstanceName   = 'MSSQLSERVER'
            ProfileName    = 'Operations'
            AccountName    = 'Alerts'
            SequenceNumber = 1
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlDatabaseMailProfileAccount : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $ProfileName

    [DscProperty(Key)]
    [System.String]
    $AccountName

    [DscProperty()]
    [Ensure]
    $Ensure = [Ensure]::Present

    [DscProperty()]
    [ValidateRange(0, 2147483647)]
    [Nullable[System.Int32]]
    $SequenceNumber

    hidden [System.Boolean] $MissingPrerequisite

    SqlDatabaseMailProfileAccount () : base ()
    {
        $this.ExcludeDscProperties += @('ProfileName', 'AccountName')
    }

    static [SqlDatabaseMailProfileAccount[]] Export()
    {
        return [SqlDatabaseMailProfileAccount]::new().ExportInstances($null)
    }

    static [SqlDatabaseMailProfileAccount[]] Export([SqlDatabaseMailProfileAccount] $filteringInstance)
    {
        return [SqlDatabaseMailProfileAccount]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $lookup = @{}
        if ($this.ProfileName)
        {
            $lookup.ProfileName = $this.ProfileName
        }

        if ($this.AccountName)
        {
            $lookup.AccountName = $this.AccountName
        }

        $links = Get-SqlDscMailProfileAccount -ServerObject $server @lookup -ErrorAction 'Stop'

        $items = foreach ($link in $links)
        {
            @{
                ProfileName    = $link.MailProfileName
                AccountName    = $link.MailAccountName
                SequenceNumber = $link.SequenceNumber
            }
        }

        return @($items)
    }

    [SqlDatabaseMailProfileAccount] Get()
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

    hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
    {
        if ($properties.Ensure -eq [Ensure]::Absent)
        {
            $properties.Clear()
            $properties.Ensure = [Ensure]::Absent
        }
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $server = $this.GetServerObject()
        $state = @{
            ServerName     = $this.ServerName
            InstanceName   = $properties.InstanceName
            ProfileName    = $properties.ProfileName
            AccountName    = $properties.AccountName
            Ensure         = [Ensure]::Absent
        }

        try
        {
            $this.MissingPrerequisite = -not (Test-SqlDscMailProfile -ServerObject $server -Name $properties.ProfileName -ErrorAction 'Stop') -or
                -not (Test-SqlDscMailAccount -ServerObject $server -Name $properties.AccountName -ErrorAction 'Stop')

            if (-not $this.MissingPrerequisite)
            {
                $lookup = @{
                    ServerObject = $server
                    ProfileName  = $properties.ProfileName
                    AccountName  = $properties.AccountName
                    ErrorAction  = 'Stop'
                }

                $link = Get-SqlDscMailProfileAccount @lookup

                if ($null -ne $link)
                {
                    $state.Ensure = [Ensure]::Present
                    $state.SequenceNumber = $link.SequenceNumber
                }
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ReadFailed -f $this.InstanceName) -ErrorRecord $_
        }

        return $state
    }

    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        if ($this.MissingPrerequisite)
        {
            New-ObjectNotFoundException -Message $this.localizedData.MissingPrerequisite
        }

        $parameters = @{
            ServerObject   = $this.GetServerObject()
            ProfileName    = $this.ProfileName
            AccountName    = $this.AccountName
            Force          = $true
            ErrorAction    = 'Stop'
        }

        try
        {
            if ($properties.Ensure -eq [Ensure]::Absent)
            {
                Remove-SqlDscMailProfileAccount @parameters
            }
            elseif ($properties.Ensure -eq [Ensure]::Present)
            {
                $sequence = $this.SequenceNumber

                if ($null -eq $sequence)
                {
                    $sequence = 1
                }

                Add-SqlDscMailProfileAccount @parameters -SequenceNumber $sequence
            }
            else
            {
                Set-SqlDscMailProfileAccount @parameters -SequenceNumber $properties.SequenceNumber
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }
    }
}
