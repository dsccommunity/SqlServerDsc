<#
    .EXAMPLE
        Manage one Database Mail account and its SMTP server.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = 'MSSQLSERVER'
            AccountName    = 'Alerts'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            Authentication = 'Windows'
        }
    }
}
