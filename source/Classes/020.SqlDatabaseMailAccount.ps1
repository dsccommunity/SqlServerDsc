<#
    .SYNOPSIS
        Manage one Database Mail account and its SMTP server.

    .DESCRIPTION
        Create a sender or update selected properties. Manage profiles and their
        account links separately. Removing an account does not remove a profile.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - The SQL Server connection account must be able to
          read Database Mail accounts and create, update or delete the selected account in _msdb_.

        ## Configure SMTP authentication

        Choose `Windows` to use the Database Engine service account. For `Basic`,
        supply **SmtpCredential** and enable encryption. DSC checks the mode
        and user name. It cannot read the stored password. To rotate only the
        password, pipe the account from `Get-SqlDscMailAccount` to
        `Set-SqlDscMailServer -Authentication Basic -SmtpCredential $credential`.
        Remove profile links before you delete the account.

        ## Export settings with DSC v3

        Use `dsc resource export` to read accounts on each local
        Database Engine instance. Supply **InstanceName** to select one instance.
        Use **AccountName** to select one Database Mail account.
        Omit unused keys. Blank keys and unsupported filters cause an error.
        Export never returns credentials, sign-in names or passwords.
        For `Basic`, supply **SmtpCredential** before you apply the export.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlDatabaseMailAccount).

    .PARAMETER AccountName
        Specify the Database Mail account name. You must supply this property.

    .PARAMETER _exist
        Set this property to `$true` or omit it to configure the account.
        Set it to `$false` to remove only this account.

    .PARAMETER EmailAddress
        Specify the sender address. Supply **MailServerName** and **EmailAddress**
        to create an account. Omit this property to keep the current address.

    .PARAMETER MailServerName
        Specify the SMTP host. Supply **EmailAddress** and **MailServerName**
        to create an account. Omit this property to keep the current host.

    .PARAMETER DisplayName
        Specify the sender name. Omit it to use the SQL Server default on
        creation or keep the current value on update.

    .PARAMETER ReplyToAddress
        Specify the address for replies. Omit it to use the SQL Server default
        on creation or keep the current value on update.

    .PARAMETER Description
        Describe the sender. Omit this property to leave the description unchanged.

    .PARAMETER TcpPort
        Specify the SMTP port from 1 through 65535. If you omit it, a new account
        uses port 25 and an existing account keeps its port.

    .PARAMETER EnableSsl
        Set this property to `$true` to encrypt SMTP traffic or `$false` to disable
        encryption. If you omit it, a new account uses no encryption and an
        existing account keeps its setting.

    .PARAMETER Authentication
        Use `Anonymous`, `Windows` or `Basic`. Supply **SmtpCredential** only
        with `Basic`. Omit both properties to keep the current authentication
        mode or use `Anonymous` for a new account.

    .PARAMETER SmtpCredential
        Supply the SMTP user name and password when **Authentication** is `Basic`.
        Otherwise, omit this property. DSC never returns the password.

    .PARAMETER SmtpUserName
        Read the user name that the account uses for Basic authentication.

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
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = 'MSSQLSERVER'
            AccountName    = 'Alerts'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            Authentication = 'Windows'
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlDatabaseMailAccount : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $AccountName

    # Microsoft DSC requires a Boolean. Omission requests presence.
    [DscProperty()]
    [System.Boolean]
    $_exist = $true

    [DscProperty()]
    [System.String]
    $EmailAddress

    [DscProperty()]
    [System.String]
    $MailServerName

    [DscProperty()]
    [System.String]
    $DisplayName

    [DscProperty()]
    [System.String]
    $ReplyToAddress

    [DscProperty()]
    [System.String]
    $Description

    [DscProperty()]
    [ValidateRange(1, 65535)]
    [Nullable[System.Int32]]
    $TcpPort

    [DscProperty()]
    [Nullable[System.Boolean]]
    $EnableSsl

    [DscProperty()]
    [ValidateSet('Anonymous', 'Windows', 'Basic')]
    [System.String]
    $Authentication

    [DscProperty()]
    [PSCredential]
    $SmtpCredential

    [DscProperty(NotConfigurable)]
    [System.String]
    $SmtpUserName

    hidden [System.Object] $CurrentAccount

    SqlDatabaseMailAccount () : base ()
    {
        $this.ExcludeDscProperties += @('AccountName', 'SmtpCredential')
    }

    static [SqlDatabaseMailAccount[]] Export()
    {
        return [SqlDatabaseMailAccount]::new().ExportInstances($null)
    }

    static [SqlDatabaseMailAccount[]] Export([SqlDatabaseMailAccount] $filteringInstance)
    {
        return [SqlDatabaseMailAccount]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $lookup = @{}
        if ($this.AccountName)
        {
            $lookup.Name = $this.AccountName
        }

        $accounts = Get-SqlDscMailAccount -ServerObject $server @lookup -ErrorAction 'Stop'

        $items = foreach ($account in $accounts)
        {
            $endpoint = Get-SqlDscMailServer -MailAccount $account -ErrorAction 'Stop'
            @{
                AccountName    = $account.Name
                EmailAddress   = $account.EmailAddress
                DisplayName    = $account.DisplayName
                ReplyToAddress = $account.ReplyToAddress
                Description    = $account.Description
                MailServerName = $endpoint.Name
                TcpPort        = $endpoint.Port
                EnableSsl      = $endpoint.EnableSsl
                Authentication = [SqlDatabaseMailAccount]::GetAuthentication($endpoint)
            }
        }

        return @($items)
    }

    hidden static [System.String] GetAuthentication([System.Object] $endpoint)
    {
        if ($endpoint.UseDefaultCredentials)
        {
            return 'Windows'
        }

        if ($endpoint.UserName)
        {
            return 'Basic'
        }

        return 'Anonymous'
    }

    [SqlDatabaseMailAccount] Get()
    {
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        return ([ResourceBase] $this).Test()
    }

    # The PowerShell adapter checks for this method on the concrete class.
    hidden [void] SetHandlesExist()
    {
        return
    }

    [void] Set()
    {
        ([ResourceBase] $this).Set()
    }

    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        if ($this._exist -and
            (($this.Authentication -eq 'Basic') -ne ($null -ne $this.SmtpCredential)))
        {
            New-ArgumentException -ArgumentName 'SmtpCredential' -Message $this.localizedData.InvalidAuthentication
        }
    }

    hidden [System.Collections.Hashtable[]] Compare([System.Collections.Hashtable] $currentState, [System.String[]] $excludeProperties)
    {
        $differences = ([ResourceBase] $this).Compare($currentState, $excludeProperties)

        # Compare only the SMTP identity. Never put a credential in Reasons.
        if ($this._exist -and $this.SmtpCredential -and
            $currentState.SmtpUserName -cne $this.SmtpCredential.UserName)
        {
            $differences += @{
                Property       = 'SmtpUserName'
                ExpectedValue  = $this.SmtpCredential.UserName
                ActualValue    = $currentState.SmtpUserName
                InDesiredState = $false
            }
        }

        return $differences
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $server = $this.GetServerObject()
        $state = @{
            ServerName     = $this.ServerName
            InstanceName   = $properties.InstanceName
            AccountName    = $properties.AccountName
            _exist         = $false
        }

        try
        {
            $this.CurrentAccount = Get-SqlDscMailAccount -ServerObject $server -Name $properties.AccountName -ErrorAction 'Stop'

            if ($null -ne $this.CurrentAccount)
            {
                $endpoint = Get-SqlDscMailServer -MailAccount $this.CurrentAccount -ErrorAction 'Stop'
                $state._exist = $true
                $state.EmailAddress = $this.CurrentAccount.EmailAddress
                $state.Description = $this.CurrentAccount.Description
                $state.DisplayName = $this.CurrentAccount.DisplayName
                $state.ReplyToAddress = $this.CurrentAccount.ReplyToAddress
                $state.MailServerName = $endpoint.Name
                $state.TcpPort = $endpoint.Port
                $state.EnableSsl = $endpoint.EnableSsl
                $state.Authentication = [SqlDatabaseMailAccount]::GetAuthentication($endpoint)

                if ($state.Authentication -eq 'Basic')
                {
                    $state.SmtpUserName = $endpoint.UserName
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
        # Updates include only changed settings and can omit _exist.
        $createAccount = $properties['_exist']

        if ($createAccount -and (-not $this.EmailAddress -or -not $this.MailServerName))
        {
            New-ArgumentException -ArgumentName 'EmailAddress' -Message $this.localizedData.CreationRequirements
        }

        $sender = @{}
        $smtp = @{}
        $changes = $properties

        if ($createAccount)
        {
            $changes = $this.CachedDesiredState
        }

        foreach ($property in @('EmailAddress', 'DisplayName', 'ReplyToAddress', 'Description'))
        {
            if ($changes.ContainsKey($property))
            {
                $sender[$property] = $changes[$property]
            }
        }

        foreach ($property in @('MailServerName', 'TcpPort', 'EnableSsl'))
        {
            if ($changes.ContainsKey($property))
            {
                $smtp[$property] = $changes[$property]
            }
        }

        if ($changes.ContainsKey('Authentication') -or $changes.ContainsKey('SmtpUserName'))
        {
            $smtp.Authentication = $this.Authentication

            if ($this.SmtpCredential)
            {
                $smtp.SmtpCredential = $this.SmtpCredential
            }
        }

        try
        {
            if (-not $this._exist)
            {
                Remove-SqlDscMailAccount -MailAccount $this.CurrentAccount -Force -ErrorAction 'Stop'
                return
            }

            if ($createAccount)
            {
                $server = $this.GetServerObject()
                New-SqlDscMailAccount -ServerObject $server -Name $this.AccountName @sender @smtp -Force -ErrorAction 'Stop'
                return
            }

            if ($sender.Count)
            {
                Set-SqlDscMailAccount -MailAccount $this.CurrentAccount @sender -Force -ErrorAction 'Stop'
            }

            if ($smtp.Count)
            {
                Set-SqlDscMailServer -MailAccount $this.CurrentAccount @smtp -Force -ErrorAction 'Stop'
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }
    }
}
