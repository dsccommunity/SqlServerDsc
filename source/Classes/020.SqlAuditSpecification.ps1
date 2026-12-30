<#
    .SYNOPSIS
        Manage a SQL Server audit specification at the server level.

    .DESCRIPTION
        Use _SqlAuditSpecification_ to select the events that a server audit
        records. The resource does not change the audit or its destination.

        ## Requirements

        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.
        - Create the server audit first. Each server audit can have only one
          server audit specification.
        - The SQL connection account must be able to read the audit and its
          specification details. For read-only checks, `VIEW ANY DEFINITION`
          on the SQL Server instance gives access to the audit views. For
          changes, grant `ALTER ANY SERVER AUDIT` on the instance. This
          permission also permits the checks.

        ## Select the events to record

        Specify **AuditName** and at least one group in **ActionGroups** or
        **ActionGroupsInclude** to create a specification. Use SMO names such
        as `FailedLoginGroup`. To list the names in your installed SQL module,
        run `[System.Enum]::GetNames([Microsoft.SqlServer.Management.Smo.AuditActionType]) -like '*Group'`.
        Select groups that your SQL Server version supports.

        Use **ActionGroups** to control the complete list. To keep groups
        that other configurations manage, use **ActionGroupsInclude** or
        **ActionGroupsExclude**, or both. Omit all three to keep the current
        groups. A group can belong to only one list.

        ## Start or stop event collection

        Enable both the server audit and the specification to collect events.
        Use _SqlAudit_ to enable the audit. Set **Enabled** to `$false` to
        pause the specification without removing groups. A change to the audit
        binding or groups temporarily stops collection for the specification.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlAuditSpecification).

    .PARAMETER Name
        Specify the name of the server audit specification on the SQL Server
        instance. Match the case of the name on a case-sensitive instance.

    .PARAMETER InstanceName
        Specify the SQL Server instance name. Use `MSSQLSERVER` for the default instance.

    .PARAMETER ServerName
        Specify the host of the SQL Server instance. The default is the target node.

    .PARAMETER Credential
        Supply a Windows account for the SQL connection. If you omit this
        property, the resource uses the account that runs the configuration.

    .PARAMETER Protocol
        Select `tcp`, `np` or `lpc` for the connection. Omit this property to
        use the client protocol order.

    .PARAMETER Port
        Specify the port number for a TCP connection. Omit this property to
        use the default port or instance discovery.

    .PARAMETER _exist
        Set this property to `$true` or omit it to create or update the specification.
        Set it to `$false` to remove only the specification. This keeps the audit.

    .PARAMETER AuditName
        Specify the server audit that receives events. To create a specification,
        supply this name and at least one group in **ActionGroups** or
        **ActionGroupsInclude**. Omit this name to keep the current audit.

    .PARAMETER ActionGroups
        Specify all SMO group names to record. The resource removes all other
        groups. Omit **ActionGroupsInclude** and **ActionGroupsExclude**.
        To create a specification, supply **AuditName** and at least one group
        here or in **ActionGroupsInclude**. If you omit all group properties,
        the resource keeps the existing groups.

    .PARAMETER ActionGroupsInclude
        Add the specified SMO groups and keep other groups unless you list
        them in **ActionGroupsExclude**. Omit **ActionGroups** and do not
        include a group that you exclude. To create a specification, supply
        **AuditName** and at least one group here or in **ActionGroups**.
        Omit this list to skip additions in a partial update.

    .PARAMETER ActionGroupsExclude
        Remove only the specified SMO groups. Omit **ActionGroups** and do
        not list these groups in **ActionGroupsInclude**. Omit this list
        to skip removals in a partial update. To create a specification
        with this list, supply **AuditName** and **ActionGroupsInclude**.

    .PARAMETER Enabled
        Set this property to `$true` to enable the specification or `$false`
        to disable it. If you omit it, new specifications start disabled
        and existing specifications keep their state.

    .PARAMETER Reasons
        Read the differences between the current settings and your configuration.

    .EXAMPLE
        SqlAuditSpecification 'LoginEvents'
        {
            InstanceName = 'MSSQLSERVER'
            Name         = 'Logins'
            AuditName    = 'Security'
            ActionGroups = @('FailedLoginGroup')
            Enabled      = $true
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlAuditSpecification : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $Name

    # Microsoft DSC requires a Boolean. Omission requests presence.
    [DscProperty()]
    [System.Boolean]
    $_exist = $true

    [DscProperty()]
    [System.String]
    $AuditName

    [DscProperty()]
    [System.String[]]
    $ActionGroups

    [DscProperty()]
    [System.String[]]
    $ActionGroupsInclude

    [DscProperty()]
    [System.String[]]
    $ActionGroupsExclude

    [DscProperty()]
    [Nullable[System.Boolean]]
    $Enabled

    hidden [System.Boolean] $MissingAudit

    SqlAuditSpecification () : base ()
    {
        # Compare audit identities separately because instance collations differ.
        $this.ExcludeDscProperties += @('Name', 'AuditName')
    }

    [SqlAuditSpecification] Get()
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

    hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
    {
        if (-not $this._exist)
        {
            return
        }

        foreach ($property in @('ActionGroups', 'ActionGroupsInclude', 'ActionGroupsExclude'))
        {
            if ($properties.ContainsKey($property))
            {
                $properties[$property] = [System.String[]] @($properties[$property] | Sort-Object -Unique)
            }
        }
    }

    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        if (-not $this._exist)
        {
            return
        }

        if ($properties.ContainsKey('ActionGroups') -and
            ($properties.ContainsKey('ActionGroupsInclude') -or $properties.ContainsKey('ActionGroupsExclude')))
        {
            New-ArgumentException -ArgumentName 'ActionGroups' -Message $this.localizedData.ConflictingLists
        }

        foreach ($group in $properties.ActionGroupsInclude)
        {
            if ($group -in $properties.ActionGroupsExclude)
            {
                New-ArgumentException -ArgumentName 'ActionGroupsInclude' -Message ($this.localizedData.Overlap -f $group)
            }
        }

        # An unknown exclusion would otherwise look like a compliant configuration.
        $actionType = 'Microsoft.SqlServer.Management.Smo.AuditActionType' -as [System.Type]

        foreach ($property in @('ActionGroups', 'ActionGroupsInclude', 'ActionGroupsExclude'))
        {
            foreach ($group in $properties[$property])
            {
                if (-not $actionType -or $group -notlike '*Group' -or $group -notin [System.Enum]::GetNames($actionType))
                {
                    New-ArgumentException -ArgumentName $property -Message ($this.localizedData.InvalidGroup -f $group)
                }
            }
        }
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $server = $this.GetServerObject()
        $this.MissingAudit = $false
        $currentState = @{
            Name         = $properties.Name
            InstanceName = $properties.InstanceName
            ServerName   = $this.ServerName
            _exist       = $false
        }

        try
        {
            $item = Get-SqlDscAuditSpecification -ServerObject $server -Name $properties.Name -ErrorAction 'Stop'

            if ($null -ne $item)
            {
                $currentState._exist = $true
                $currentState.AuditName = $item.AuditName
                $currentState.Enabled = $item.Enabled
                $currentState.ActionGroups = $item.ActionGroups

                # Report which requested inclusions and exclusions are already satisfied.
                if ($null -ne $this.ActionGroupsInclude)
                {
                    $currentState.ActionGroupsInclude = [System.String[]] $item.ActionGroups.Where({
                        $_ -in $this.ActionGroupsInclude
                    })
                }

                if ($null -ne $this.ActionGroupsExclude)
                {
                    $currentState.ActionGroupsExclude = [System.String[]] @(
                        $this.ActionGroupsExclude.Where({ $_ -notin $item.ActionGroups }) | Sort-Object -Unique
                    )
                }
            }

            if ($this._exist -and $this.AuditName)
            {
                # Only a missing audit produces a non-terminating error. Read failures terminate.
                $audit = Get-SqlDscAudit -ServerObject $server -Name $this.AuditName -Refresh -ErrorAction 'SilentlyContinue'
                $this.MissingAudit = $null -eq $audit
                $currentState.AuditMatches = $null -ne $item -and $null -ne $audit -and $audit.Guid -eq $item.Guid
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ReadFailed -f $properties.Name) -ErrorRecord $_
        }

        return $currentState
    }

    hidden [System.Collections.Hashtable[]] Compare([System.Collections.Hashtable] $currentState, [System.String[]] $excludeProperties)
    {
        $differences = ([ResourceBase] $this).Compare($currentState, $excludeProperties)

        if ($currentState.ContainsKey('AuditMatches') -and -not $currentState.AuditMatches)
        {
            $differences += @{
                Property       = 'AuditName'
                ExpectedValue  = $this.AuditName
                ActualValue    = $currentState.AuditName
                InDesiredState = $false
            }
        }

        return $differences
    }

    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        if ($this.MissingAudit)
        {
            New-ObjectNotFoundException -Message ($this.localizedData.AuditMissing -f $this.AuditName)
        }

        $parameters = @{
            ServerObject = $this.GetServerObject()
            Name         = $this.Name
            Force        = $true
            ErrorAction  = 'Stop'
        }

        # Updates include only changed settings and can omit _exist.
        $createSpecification = $properties['_exist']

        if ($createSpecification)
        {
            $groups = $this.ActionGroups

            if ($null -eq $groups)
            {
                $groups = $this.ActionGroupsInclude
            }

            if (-not $this.AuditName -or -not $groups)
            {
                New-ArgumentException -ArgumentName 'AuditName' -Message $this.localizedData.CreationRequirements
            }

            $parameters.AuditName = $this.AuditName
            $parameters.ActionGroups = $groups

            if ($null -ne $this.Enabled)
            {
                $parameters.Enabled = $this.Enabled
            }
        }

        try
        {
            if (-not $this._exist)
            {
                Remove-SqlDscAuditSpecification @parameters
            }
            elseif ($createSpecification)
            {
                New-SqlDscAuditSpecification @parameters
            }
            else
            {
                Set-SqlDscAuditSpecification @parameters @properties
            }
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.Name) -ErrorRecord $_
        }
    }
}
