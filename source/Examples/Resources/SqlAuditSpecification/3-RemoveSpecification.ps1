<#
    .EXAMPLE
        Remove the Logins specification. Keep the server audit.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName = 'MSSQLSERVER'
            Name         = 'Logins'
            Ensure       = 'Absent'
        }
    }
}
