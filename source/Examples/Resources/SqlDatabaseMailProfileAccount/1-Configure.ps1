<#
    .EXAMPLE
        Manage one account link in a Database Mail profile. Create the account and profile first.
#>
Configuration Example
{
    Import-DscResource -ModuleName SqlServerDsc

    node localhost
    {
        SqlDatabaseMailProfileAccount MailSettings
        {
            InstanceName   = 'MSSQLSERVER'
            _exist         = $true
            ProfileName    = 'Operations'
            AccountName    = 'Alerts'
            SequenceNumber = 1
        }
    }
}
