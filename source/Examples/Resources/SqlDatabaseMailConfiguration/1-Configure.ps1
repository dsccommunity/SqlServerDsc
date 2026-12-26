<#
    .EXAMPLE
        Set the Database Mail logging level for a SQL Server instance.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlDatabaseMailConfiguration MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            LoggingLevel = 'Extended'
        }
    }
}
