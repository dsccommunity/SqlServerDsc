<#
    .SYNOPSIS
        Select a Database Mail profile for SQL Server Agent.

    .DESCRIPTION
        Select one existing profile. Removing the association leaves the profile
        and other Database Mail settings intact.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - The SQL Server connection account must be able to
          read profiles in _msdb_ and read and change the SQL Server Agent mail settings.

        ## Select a profile

        Create the profile first. Only one profile can be active. Configure
        only one association as present. Restart SQL Server Agent after a change.
        DSC does not restart the service.

        ## Export settings with DSC v3

        Use `dsc resource export` to read the active profile on each local
        Database Engine instance. Supply **InstanceName** to select one instance.
        Use **ProfileName** to check for a specific active profile.
        Omit unused keys. Blank keys and unsupported filters cause an error.
        Export never returns credentials, sign-in names or passwords.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlAgentMail).

    .PARAMETER ProfileName
        Specify the Database Mail profile name. You must supply this property.

    .PARAMETER _exist
        Set this property to `$true` or omit it to configure the association.
        Set it to `$false` to remove only this association.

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
        SqlAgentMail MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlAgentMail : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $ProfileName

    # Microsoft DSC requires a Boolean. Omission requests presence.
    [DscProperty()]
    [System.Boolean]
    $_exist = $true

    hidden [System.Boolean] $MissingProfile

    SqlAgentMail () : base ()
    {
        $this.ExcludeDscProperties += @('ProfileName')
    }

    static [SqlAgentMail[]] Export()
    {
        return [SqlAgentMail]::new().ExportInstances($null)
    }

    static [SqlAgentMail[]] Export([SqlAgentMail] $filteringInstance)
    {
        return [SqlAgentMail]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $agent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
        if ($agent.AgentMailType -ne 'DatabaseMail' -or -not $agent.DatabaseMailProfile)
        {
            return @()
        }

        $active = Get-SqlDscMailProfile -ServerObject $server -Name $agent.DatabaseMailProfile -ErrorAction 'Stop'
        if ($null -eq $active)
        {
            return @()
        }

        if ($this.ProfileName)
        {
            $requested = Get-SqlDscMailProfile -ServerObject $server -Name $this.ProfileName -ErrorAction 'Stop'
            if ($null -eq $requested -or $active.ID -ne $requested.ID)
            {
                return @()
            }
        }

        return @(@{
            ProfileName = $active.Name
        })
    }

    [SqlAgentMail] Get()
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

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $server = $this.GetServerObject()
        $state = @{
            ServerName   = $this.ServerName
            InstanceName = $properties.InstanceName
            ProfileName  = $properties.ProfileName
            _exist       = $false
        }

        try
        {
            $mailProfile = Get-SqlDscMailProfile -ServerObject $server -Name $properties.ProfileName -ErrorAction 'Stop'
            $this.MissingProfile = $null -eq $mailProfile

            if (-not $this.MissingProfile)
            {
                $agent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'

                if ($agent.AgentMailType -eq 'DatabaseMail' -and $agent.DatabaseMailProfile)
                {
                    $active = Get-SqlDscMailProfile -ServerObject $server -Name $agent.DatabaseMailProfile -ErrorAction 'Stop'

                    if ($null -ne $active -and $active.ID -eq $mailProfile.ID)
                    {
                        $state._exist = $true
                    }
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
        if ($this.MissingProfile)
        {
            New-ObjectNotFoundException -Message $this.localizedData.MissingProfile
        }

        $server = $this.GetServerObject()

        try
        {
            if (-not $this._exist)
            {
                Disable-SqlDscAgentMail -ServerObject $server -Force -ErrorAction 'Stop'
            }
            else
            {
                Set-SqlDscAgentMail -ServerObject $server -ProfileName $this.ProfileName -Force -ErrorAction 'Stop'
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }
    }
}
