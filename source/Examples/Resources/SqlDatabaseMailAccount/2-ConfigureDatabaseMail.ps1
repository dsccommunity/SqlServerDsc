<#
    .EXAMPLE
        Enable Database Mail and use Basic authentication with encrypted SMTP.
        Supply the SMTP credential when you compile the configuration. Use a
        certificate to protect credentials in the MOF. The profile becomes the
        public default. Restart SQL Server Agent after the profile changes.
#>
Configuration Example
{
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $SmtpCredential
    )

    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlConfiguration EnableMail
        {
            InstanceName = 'MSSQLSERVER'
            OptionName   = 'Database Mail XPs'
            OptionValue  = 1
        }

        SqlDatabaseMailConfiguration Logging
        {
            InstanceName = 'MSSQLSERVER'
            LoggingLevel = 'Extended'
            DependsOn    = '[SqlConfiguration]EnableMail'
        }

        SqlDatabaseMailAccount Sender
        {
            InstanceName   = 'MSSQLSERVER'
            AccountName    = 'Alerts'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            TcpPort        = 587
            EnableSsl      = $true
            Authentication = 'Basic'
            SmtpCredential = $SmtpCredential
            DependsOn      = '[SqlConfiguration]EnableMail'
        }

        SqlDatabaseMailProfile Operations
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
            PublicAccess = 'Default'
            DependsOn    = '[SqlConfiguration]EnableMail'
        }

        SqlDatabaseMailProfileAccount Primary
        {
            InstanceName   = 'MSSQLSERVER'
            ProfileName    = 'Operations'
            AccountName    = 'Alerts'
            SequenceNumber = 1
            DependsOn      = @(
                '[SqlDatabaseMailAccount]Sender'
                '[SqlDatabaseMailProfile]Operations'
            )
        }

        SqlAgentMail Notifications
        {
            InstanceName = 'MSSQLSERVER'
            ProfileName  = 'Operations'
            DependsOn    = '[SqlDatabaseMailProfileAccount]Primary'
        }
    }
}
