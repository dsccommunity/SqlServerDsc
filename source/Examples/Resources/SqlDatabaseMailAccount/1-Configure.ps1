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
            _exist         = $true
            AccountName    = 'Alerts'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            Authentication = 'Windows'
        }
    }
}
