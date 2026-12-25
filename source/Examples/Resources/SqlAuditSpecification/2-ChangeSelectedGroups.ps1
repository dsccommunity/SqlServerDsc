<#
    .EXAMPLE
        Update an existing specification. Add failed logins and remove successful
        logins. Keep other groups and the current enabled state.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlAuditSpecification LoginEvents
        {
            InstanceName        = 'MSSQLSERVER'
            Name                = 'Logins'
            ActionGroupsInclude = @('FailedLoginGroup')
            ActionGroupsExclude = @('SuccessfulLoginGroup')
        }
    }
}
