<#
    .SYNOPSIS
        Keep one installed SQL Server instance at an approved patch level.

    .DESCRIPTION
        Use a local folder or network share to approve SQL Server updates.
        The resource checks the folder on every run. It installs at most one update.

        ## Requirements

        - The target node must run Windows.
        - The target instance must run _SQL Server Database Engine_ 2017 or later.
        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed. For SQL Server 2017 use _SqlServer_.
        - The execution account must be able to read local SQL Server registration,
          check the service and connect to the running instance. To install, it
          must also be able to run SQL Server Setup with elevated privileges.

        ## Approve an update

        Use a standalone instance. Use a separate _Service_ resource to start
        the engine if necessary. Specify **Path** to use the highest applicable
        build. Add **MaximumVersion** to hold back newer builds. To approve a
        single file instead, specify **Package**. A minimum without a path checks
        the baseline only. Supply the executable locally for offline servicing.

        Keep the current servicing branch by default. Choose `CumulativeUpdate`
        to move from RTM or GDR to CU servicing. Install a CU before you apply
        a CU security update. A build on a different branch cannot establish
        that an instance has a particular security fix.

        ## Plan maintenance

        Prepare a manual recovery plan. This resource cannot roll back updates.
        Setup can restart services and update shared components. For availability
        groups, schedule each standalone replica and manage failover separately.
        Failover cluster instances are unsupported.

        If Windows already needs a reboot, restart it before you retry. After
        Setup requests a reboot, the LCM controls it unless you suppress the
        request. Verify the running build before the next update.

        ## Export a baseline

        Use `dsc resource export` to read local instances. Supply a filter such
        as `{"InstanceName":"Sales"}` to select one. The export sets the observed
        build as the minimum. Supply a package source, share credentials if needed
        and license acceptance before you apply changes.

        ## Known issues

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlServerUpdate).

    .PARAMETER InstanceName
        Specify the local SQL Server instance. Use `MSSQLSERVER` for the default instance.

    .PARAMETER ServerName
        Use the local computer name or omit this property. Remote servicing is unsupported.

    .PARAMETER Protocol
        Omit the protocol for local servicing. You can specify a connection protocol for
        export.

    .PARAMETER Port
        Omit the port for local servicing. You can specify a connection port for export.

    .PARAMETER Credential
        Omit this property for servicing. You can supply a SQL Server connection credential
        for export.

    .PARAMETER Path
        Specify the approved folder or share. Omit it only for a minimum build check.

    .PARAMETER Package
        Pin a file name in **Path**. Omit **MinimumVersion** and **MaximumVersion**.
        Otherwise the resource selects the highest applicable build.

    .PARAMETER MinimumVersion
        Specify the lowest allowed four-part build. Omit **Package**. Without this setting
        there is no lower limit.

    .PARAMETER MaximumVersion
        Specify the highest four-part build to install from **Path**. Omit **Package**. The
        resource never downgrades a newer build. The default has no upper limit.

    .PARAMETER ServicingPolicy
        Keep `CurrentBranch` to preserve CU or GDR servicing. RTM defaults to GDR. Use `Gdr`
        for GDR only or `CumulativeUpdate` to permit CU servicing.

    .PARAMETER BuildReferencePath
        Specify an offline Microsoft builds workbook to resolve unknown package branches.
        Omit it to use embedded metadata only.

    .PARAMETER SourceCredential
        Supply read access to a network share. Omit this property to use the execution
        account.

    .PARAMETER AcceptLicensingTerms
        Set this property to true to accept the license before installation. Read operations
        do not require consent.

    .PARAMETER SuppressReboot
        Set this property to true to prevent an LCM reboot request. The default permits the
        request. SQL Server services can still restart.

    .PARAMETER InstalledVersion
        Read the running four-part build. A stopped or missing engine has no running
        version.

    .PARAMETER ServicingBranch
        Read the observed servicing branch.

    .PARAMETER Status
        Read the local engine status. Check the service if the status is `Stopped`.

    .PARAMETER Reasons
        Read why the instance needs an update or what prevents it from meeting
        the policy. An empty array indicates that the instance meets the policy.

    .EXAMPLE
        SqlServerUpdate Approved
        {
            InstanceName         = 'Sales'
            Path                 = 'C:\Approved'
            AcceptLicensingTerms = $true
        }
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlServerUpdate : SqlResourceBase
{
    [DscProperty()]
    [System.String]
    $Path

    [DscProperty()]
    [System.String]
    $Package

    [DscProperty()]
    [System.String]
    $MinimumVersion

    [DscProperty()]
    [System.String]
    $MaximumVersion

    [DscProperty()]
    [ValidateSet('CurrentBranch', 'Gdr', 'CumulativeUpdate')]
    [System.String]
    $ServicingPolicy

    [DscProperty()]
    [System.String]
    $BuildReferencePath

    [DscProperty()]
    [PSCredential]
    $SourceCredential

    [DscProperty()]
    [Nullable[System.Boolean]]
    $AcceptLicensingTerms

    [DscProperty()]
    [Nullable[System.Boolean]]
    $SuppressReboot

    [DscProperty(NotConfigurable)]
    [System.String]
    $InstalledVersion

    [DscProperty(NotConfigurable)]
    [System.String]
    $ServicingBranch

    [DscProperty(NotConfigurable)]
    [System.String]
    $Status

    hidden [System.String] $observedStatus

    SqlServerUpdate () : base ()
    {
        # SqlResourceBase supplies the local name and connection exclusions.
    }

    [SqlServerUpdate] Get()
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
        # A policy is satisfied when the assessment reports no differences.
        $properties.Clear()
        $properties.Reasons = @()
    }

    hidden [System.Collections.Hashtable] PolicyParameters()
    {
        $parameters = @{
            InstanceName = $this.InstanceName
            ErrorAction  = 'Stop'
        }

        foreach ($name in @('Path', 'Package', 'MinimumVersion', 'MaximumVersion', 'ServicingPolicy', 'BuildReferencePath', 'SourceCredential'))
        {
            if ($null -ne $this.$name)
            {
                $parameters[$name] = $this.$name
            }
        }

        return $parameters
    }

    hidden [System.Boolean] IsLocalTarget()
    {
        $localName = $null
        try
        {
            $localName = Get-ComputerName -ErrorAction 'Stop'
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ReadFailed -f $this.InstanceName) -ErrorRecord $_
        }

        return $this.ServerName -eq $localName
    }

    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $state = @{}
        if (-not $this.IsLocalTarget() -or $this.Credential -or $this.Protocol -or $this.Port)
        {
            New-ArgumentException -ArgumentName 'ServerName' -Message $this.localizedData.LocalOnly
        }

        try
        {
            if ($this.Path -or $this.MinimumVersion)
            {
                $parameters = $this.PolicyParameters()
                $assessment = Test-SqlDscServerUpdate @parameters -Detailed
                $build = $assessment.Build
                $reasonCode = $assessment.ReasonCode
                $phrase = $assessment.Reason
            }
            else
            {
                # Get can be called with just the instance key.
                $build = Get-SqlDscDatabaseEngineBuild -InstanceName $properties.InstanceName -ErrorAction 'Stop'
                $reasonCode = 'Path'
                $phrase = $this.localizedData.MissingPolicy
            }

            $this.observedStatus = $build.Status
            $state = @{
                InstalledVersion = [System.String] $build.Version
                ServicingBranch  = $build.ServicingBranch
                Status           = $build.Status
                Reasons          = @()
            }

            if ($reasonCode)
            {
                $state.Reasons = @(
                    @{
                        Code   = 'SqlServerUpdate:SqlServerUpdate:{0}' -f $reasonCode
                        Phrase = $phrase
                    }
                )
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
        if ($this.observedStatus -ne 'Running')
        {
            New-ObjectNotFoundException -Message ($this.localizedData.MissingInstance -f $this.InstanceName)
        }

        if (-not $this.Path)
        {
            New-ObjectNotFoundException -Message ($this.localizedData.MissingSource -f $this.InstanceName)
        }

        $parameters = $this.PolicyParameters()
        $parameters.AcceptLicensingTerms = $true -eq $this.AcceptLicensingTerms
        $parameters.Force = $true
        $result = $null

        try
        {
            $result = Update-SqlDscServerPatchLevel @parameters
        }
        catch
        {
            New-InvalidOperationException -Message ($this.localizedData.ChangeFailed -f $this.InstanceName) -ErrorRecord $_
        }

        if ($result.Status -eq 'SkippedPendingReboot')
        {
            New-InvalidOperationException -Message ($this.localizedData.PendingRestart -f $this.InstanceName)
        }

        if ($result.RebootRequired -and $result.Status -in @('Installed', 'RebootRequired') -and -not $this.SuppressReboot)
        {
            try
            {
                Set-DscMachineRebootRequired -ErrorAction 'Stop'
            }
            catch
            {
                New-InvalidOperationException -Message ($this.localizedData.RebootFailed -f $this.InstanceName) -ErrorRecord $_
            }
        }
    }

    static [SqlServerUpdate[]] Export()
    {
        return [SqlServerUpdate]::new().ExportInstances($null)
    }

    static [SqlServerUpdate[]] Export([SqlServerUpdate] $filteringInstance)
    {
        return [SqlServerUpdate]::new().ExportInstances($filteringInstance)
    }

    hidden [SqlResourceBase[]] GetExportTargets()
    {
        if (-not $this.IsLocalTarget())
        {
            New-ArgumentException -ArgumentName 'ServerName' -Message $this.localizedData.LocalOnly
        }

        # The base connects directly for an explicit name. First distinguish
        # an absent local instance from a failed connection.
        if ($this.InstanceName)
        {
            try
            {
                $instances = Get-SqlDscInstalledInstance -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
                if ($this.InstanceName -notin @($instances.InstanceName))
                {
                    return @()
                }
            }
            catch
            {
                New-InvalidOperationException -Message ($this.localizedData.DiscoveryFailed -f $this.InstanceName) -ErrorRecord $_
            }
        }

        return ([SqlResourceBase] $this).GetExportTargets()
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $build = $null
        try
        {
            $build = Get-SqlDscDatabaseEngineBuild -ServerObject $server -ErrorAction 'Stop'
        }
        catch
        {
            New-InvalidOperationException -Message $this.localizedData.Unsupported
        }

        if ($build.Status -ne 'Running' -or $false -ne $build.IsClustered -or
            $build.ServicingBranch -notin @('Rtm', 'Gdr', 'CumulativeUpdate') -or -not $build.Version)
        {
            New-InvalidOperationException -Message $this.localizedData.Unsupported
        }

        $policy = 'Gdr'
        if ($build.ServicingBranch -eq 'CumulativeUpdate')
        {
            $policy = 'CumulativeUpdate'
        }

        return @(@{
            MinimumVersion  = $build.Version.ToString()
            ServicingPolicy = $policy
        })
    }
}
