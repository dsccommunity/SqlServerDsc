<#
    .SYNOPSIS
        Apply the Create configuration for SqlDatabaseMailProfileAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfileAccount_Create_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfileAccount_Create_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfileAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            AccountName    = $Node.AccountName
            Ensure         = 'Present'
            SequenceNumber = 1
        }
    }
}

<#
    .SYNOPSIS
        Apply the Update configuration for SqlDatabaseMailProfileAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfileAccount_Update_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfileAccount_Update_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfileAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            AccountName    = $Node.AccountName
            Ensure         = 'Present'
            SequenceNumber = 2
        }
    }
}

<#
    .SYNOPSIS
        Apply the Remove configuration for SqlDatabaseMailProfileAccount.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfileAccount_Remove_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfileAccount_Remove_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfileAccount MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            AccountName    = $Node.AccountName
            Ensure         = 'Absent'
        }
    }
}
