<#
    .SYNOPSIS
        Apply the Verbose configuration for SqlDatabaseMailConfiguration.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailConfiguration_Verbose_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailConfiguration_Verbose_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailConfiguration MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            LoggingLevel   = 'Verbose'
        }
    }
}

<#
    .SYNOPSIS
        Apply the Extended configuration for SqlDatabaseMailConfiguration.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlDatabaseMailConfiguration_Extended_Config @configurationParameters
#>
Configuration DSC_SqlDatabaseMailConfiguration_Extended_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlDatabaseMailConfiguration MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            LoggingLevel   = 'Extended'
        }
    }
}
