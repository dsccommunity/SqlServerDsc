<#
    .EXAMPLE
        Create and enable a server audit and record only successful and failed
        logins. Remove any other groups from the Logins specification.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlAudit Security
        {
            InstanceName = 'MSSQLSERVER'
            Name         = 'Security'
            LogType      = 'ApplicationLog'
            Enabled      = $true
        }

        SqlAuditSpecification LoginEvents
        {
            InstanceName = 'MSSQLSERVER'
            Name         = 'Logins'
            AuditName    = 'Security'
            ActionGroups = @('FailedLoginGroup', 'SuccessfulLoginGroup')
            Enabled      = $true
            DependsOn    = '[SqlAudit]Security'
        }
    }
}
