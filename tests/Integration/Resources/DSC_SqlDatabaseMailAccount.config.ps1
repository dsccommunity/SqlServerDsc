<#
    .SYNOPSIS
        Apply the Create configuration for SqlDatabaseMailAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailAccount_Create_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailAccount_Create_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            AccountName    = $Node.AccountName
            Ensure         = 'Present'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            TcpPort        = 587
            Authentication = 'Windows'
        }
    }
}

<#
    .SYNOPSIS
        Apply the Basic configuration for SqlDatabaseMailAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailAccount_Basic_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailAccount_Basic_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            AccountName    = $Node.AccountName
            Ensure         = 'Present'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            TcpPort        = 587
            Authentication = 'Basic'
            SmtpCredential = $Node.SmtpCredential
        }
    }
}

<#
    .SYNOPSIS
        Apply the Update configuration for SqlDatabaseMailAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailAccount_Update_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailAccount_Update_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            AccountName    = $Node.AccountName
            Ensure         = 'Present'
            DisplayName    = 'Team'
            Authentication = 'Anonymous'
            TcpPort        = 25
            EnableSsl      = $false
        }
    }
}

<#
    .SYNOPSIS
        Apply the Remove configuration for SqlDatabaseMailAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailAccount_Remove_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailAccount_Remove_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            AccountName    = $Node.AccountName
            Ensure         = 'Absent'
        }
    }
}
