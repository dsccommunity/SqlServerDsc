<#
    .SYNOPSIS
        Apply the Create configuration for SqlDatabaseMailProfile.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfile_Create_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfile_Create_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfile MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            Ensure         = 'Present'
            Description    = 'Alerts'
            PublicAccess   = 'Public'
        }
    }
}

<#
    .SYNOPSIS
        Apply the Update configuration for SqlDatabaseMailProfile.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfile_Update_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfile_Update_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfile MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            Ensure         = 'Present'
            Description    = 'Operations'
            PublicAccess   = 'Private'
        }
    }
}

<#
    .SYNOPSIS
        Apply the Remove configuration for SqlDatabaseMailProfile.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailProfile_Remove_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailProfile_Remove_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailProfile MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            Ensure         = 'Absent'
        }
    }
}
