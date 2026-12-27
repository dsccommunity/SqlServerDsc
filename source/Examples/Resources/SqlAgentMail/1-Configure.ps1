<#
    .EXAMPLE
        Select a Database Mail profile for SQL Server Agent. Create the Operations profile first.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlAgentMail MailSettings
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
        }
    }
}
