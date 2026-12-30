<#
    .SYNOPSIS
        Apply the default configuration for SqlAgentMail.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlAgentMail_Default_Config @configurationParameters
#>
Configuration DSC_SqlAgentMail_Default_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAgentMail MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
        }
    }
}

<#
    .SYNOPSIS
        Apply the Create configuration for SqlAgentMail.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlAgentMail_Create_Config @configurationParameters
#>
Configuration DSC_SqlAgentMail_Create_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAgentMail MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            _exist         = $true
        }
    }
}

<#
    .SYNOPSIS
        Apply the Remove configuration for SqlAgentMail.

    .DESCRIPTION
        Configure the Database Mail settings on the integration test instance.

    .EXAMPLE
        DSC_SqlAgentMail_Remove_Config @configurationParameters
#>
Configuration DSC_SqlAgentMail_Remove_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlAgentMail MailSettings
        {
            InstanceName   = $Node.InstanceName
            Credential     = $Node.Credential
            ProfileName    = $Node.ProfileName
            _exist         = $false
        }
    }
}
