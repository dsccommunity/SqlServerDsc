<#
    .EXAMPLE
        Manage one Database Mail profile.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlDatabaseMailProfile MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
            PublicAccess = 'Public'
        }
    }
}
