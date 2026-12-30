<#
    .SYNOPSIS
        Create and enable the server audit specification.

    .DESCRIPTION
        Record failed logins and backup and restore events in the test audit.

    .EXAMPLE
        DSC_SqlAuditSpecification_Create_Config @configurationParameters
#>
Configuration DSC_SqlAuditSpecification_Create_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName = $Node.InstanceName
            Name         = $Node.SpecificationName
            Credential   = $Node.Credential
            AuditName    = $Node.AuditName
            ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
            Enabled      = $true
        }
    }
}

<#
    .SYNOPSIS
        Change selected audit groups.

    .DESCRIPTION
        Record successful logins instead of failed logins. Keep the backup
        and restore group and the current enabled state.

    .EXAMPLE
        DSC_SqlAuditSpecification_Partial_Config @configurationParameters
#>
Configuration DSC_SqlAuditSpecification_Partial_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName        = $Node.InstanceName
            Name                = $Node.SpecificationName
            Credential          = $Node.Credential
            _exist              = $true
            ActionGroupsInclude = @('SuccessfulLoginGroup')
            ActionGroupsExclude = @('FailedLoginGroup')
        }
    }
}

<#
    .SYNOPSIS
        Replace the audit groups and disable the specification.

    .DESCRIPTION
        Keep only the audit change group and stop event collection.

    .EXAMPLE
        DSC_SqlAuditSpecification_Replace_Config @configurationParameters
#>
Configuration DSC_SqlAuditSpecification_Replace_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName = $Node.InstanceName
            Name         = $Node.SpecificationName
            Credential   = $Node.Credential
            ActionGroups = @('AuditChangeGroup')
            Enabled      = $false
        }
    }
}

<#
    .SYNOPSIS
        Remove the server audit specification.

    .DESCRIPTION
        Remove the test specification and keep its server audit.

    .EXAMPLE
        DSC_SqlAuditSpecification_Remove_Config @configurationParameters
#>
Configuration DSC_SqlAuditSpecification_Remove_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName = $Node.InstanceName
            Name         = $Node.SpecificationName
            Credential   = $Node.Credential
            _exist       = $false
        }
    }
}
