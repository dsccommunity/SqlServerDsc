<#
    .SYNOPSIS
        Manage one Database Mail profile.

    .DESCRIPTION
        Manage the description and public access independently of the accounts
        in the profile. DSC preserves private grants when you update the profile.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - The SQL Server connection account must be able to
          read profiles and their principals and change the selected profile and its public grant in _msdb_.

        ## Make a profile public

        Set **PublicAccess** to `Public` to grant access or `Default` to also
        replace the previous public default. Users still need permission to send mail.
        Remove account links and change the SQL Server Agent profile before deletion.

        ## Export settings with DSC v3

        Use `dsc resource export` to read profiles on each local
        Database Engine instance. Supply **InstanceName** to select one instance.
        Use **ProfileName** to select one profile.
        Omit unused keys. Blank keys and unsupported filters cause an error.
        Export never returns credentials, sign-in names or passwords.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlDatabaseMailProfile).

    .PARAMETER ProfileName
        Specify the Database Mail profile name. You must supply this property.

    .PARAMETER Ensure
        Use `Present` to configure the profile or `Absent` to remove it.
        The default is `Present`.

    .PARAMETER Description
        Describe the profile. Omit this property to leave the description unchanged.

    .PARAMETER PublicAccess
        Use `Private` to remove public access, `Public` for public access without
        default status, or `Default` to select the public default. If you omit it,
        DSC creates a private profile or keeps the current access.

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
        SqlDatabaseMailProfile MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
            PublicAccess = 'Public'
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlDatabaseMailProfile : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $ProfileName

    [DscProperty()]
    [Ensure]
    $Ensure = [Ensure]::Present

    [DscProperty()]
    [System.String]
    $Description

    [DscProperty()]
    [ValidateSet('Private', 'Public', 'Default')]
    [System.String]
    $PublicAccess

    hidden [System.Object] $CurrentProfile

    SqlDatabaseMailProfile () : base ()
    {
        $this.ExcludeDscProperties += @('ProfileName')
    }

    static [SqlDatabaseMailProfile[]] Export()
    {
        return [SqlDatabaseMailProfile]::new().ExportInstances($null)
    }

    static [SqlDatabaseMailProfile[]] Export([SqlDatabaseMailProfile] $filteringInstance)
    {
        return [SqlDatabaseMailProfile]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $lookup = @{}
        if ($this.ProfileName)
        {
            $lookup.Name = $this.ProfileName
        }

        $profiles = Get-SqlDscMailProfile -ServerObject $server @lookup -ErrorAction 'Stop'

        $items = foreach ($mailProfile in $profiles)
        {
            @{
                ProfileName  = $mailProfile.Name
                Description  = $mailProfile.Description
                PublicAccess = $mailProfile.PublicAccess
            }
        }

        return @($items)
    }

    [SqlDatabaseMailProfile] Get()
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
            ServerName   = $this.ServerName
            InstanceName = $properties.InstanceName
            ProfileName  = $properties.ProfileName
            Ensure       = [Ensure]::Absent
        }

        try
        {
            $this.CurrentProfile = Get-SqlDscMailProfile -ServerObject $server -Name $properties.ProfileName -ErrorAction 'Stop'

            if ($null -ne $this.CurrentProfile)
            {
                $state.Ensure = [Ensure]::Present
                $state.Description = $this.CurrentProfile.Description
                $state.PublicAccess = $this.CurrentProfile.PublicAccess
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
        $parameters = @{
            ServerObject = $this.GetServerObject()
            Name         = $this.ProfileName
            Force        = $true
            ErrorAction  = 'Stop'
        }

        if ($properties.ContainsKey('Description'))
        {
            $parameters.Description = $this.Description
        }

        try
        {
            if ($properties.Ensure -eq [Ensure]::Absent)
            {
                Remove-SqlDscMailProfile -MailProfile $this.CurrentProfile -Force -ErrorAction 'Stop'
                return
            }

            if ($properties.Ensure -eq [Ensure]::Present)
            {
                New-SqlDscMailProfile @parameters
                $parameters.Remove('Description')

                if (-not $this.PublicAccess -or $this.PublicAccess -eq 'Private')
                {
                    return
                }
            }

            if ($properties.ContainsKey('PublicAccess'))
            {
                $parameters.PublicAccess = $this.PublicAccess
            }

            Set-SqlDscMailProfile @parameters
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }
    }
}
