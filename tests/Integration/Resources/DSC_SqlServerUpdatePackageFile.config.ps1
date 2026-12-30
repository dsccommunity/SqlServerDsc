<#
    .SYNOPSIS
        Stages an approved update without an explicit existence setting.

    .DESCRIPTION
        Saves GDR KB5042211 as the executable selected by DestinationPath.

    .EXAMPLE
        DSC_SqlServerUpdatePackageFile_Default_Config @configurationParameters
#>
Configuration DSC_SqlServerUpdatePackageFile_Default_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlServerUpdatePackageFile ApprovedPackage
        {
            DestinationPath = $Node.DestinationPath
            KB              = 'KB5042211'
        }
    }
}

<#
    .SYNOPSIS
        Stages one approved SQL Server update.

    .DESCRIPTION
        Saves GDR KB5042211 as the executable selected by DestinationPath.

    .EXAMPLE
        DSC_SqlServerUpdatePackageFile_Present_Config @configurationParameters
#>
Configuration DSC_SqlServerUpdatePackageFile_Present_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlServerUpdatePackageFile ApprovedPackage
        {
            DestinationPath = $Node.DestinationPath
            KB              = 'KB5042211'
            _exist          = $true
        }
    }
}

<#
    .SYNOPSIS
        Removes one approved SQL Server update file.

    .DESCRIPTION
        Removes the executable selected by DestinationPath from the cache.

    .EXAMPLE
        DSC_SqlServerUpdatePackageFile_Absent_Config @configurationParameters
#>
Configuration DSC_SqlServerUpdatePackageFile_Absent_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlServerUpdatePackageFile ApprovedPackage
        {
            DestinationPath = $Node.DestinationPath
            _exist          = $false
        }
    }
}
