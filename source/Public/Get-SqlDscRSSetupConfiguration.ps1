<#
    .SYNOPSIS
        Gets the SQL Server Reporting Services or Power BI Report Server setup
        configuration from the Registry.

    .DESCRIPTION
        Gets the SQL Server Reporting Services and Power BI Report Server setup
        configuration information from the Registry. This includes information like
        instance name, installation folder, service name, error dump directory,
        customer feedback settings, error reporting settings, virtual root, configuration
        file path, and various version information of the installed Reporting Services
        instance. By default, the command also queries the report server WMI
        provider through CIM for edition and SharePoint integration information.

        When no InstanceName is specified, it returns configuration information for all
        installed Reporting Services instances. Missing registry metadata is returned
        as null.

    .PARAMETER InstanceName
        Specifies the instance name to return configuration information for.
        If not specified, configuration information for all Reporting Services
        and Power BI Report Server instances will be returned.

    .PARAMETER RegistryOnly
        Read only the registry to check an installation when the report server
        WMI provider is unavailable. The command skips the CIM query and returns
        `$null` for `EditionID`, `EditionName`, and `IsSharePointIntegrated`.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration

        Returns configuration information about all SQL Server Reporting Services
        and Power BI Report Server instances.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS'

        Returns configuration information about the SQL Server Reporting Services
        instance 'SSRS'.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'PBIRS'

        Returns configuration information about the Power BI Report Server
        instance 'PBIRS'.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -RegistryOnly

        Get the registry settings for SSRS without querying the WMI provider.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -RegistryOnly

        Get the registry settings for all installed report server instances.

    .INPUTS
        None.

    .OUTPUTS
        `PSCustomObject[]`

        Returns an array of custom objects containing Reporting Services configuration
        information including instance name, installation folder, service details, version
        information, and additional properties.
#>
function Get-SqlDscRSSetupConfiguration
{
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (
        [Parameter()]
        [System.String]
        $InstanceName,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $RegistryOnly
    )

    $reportingServicesInstances = @()

    # Get all Reporting Services instances or filter by specified instance name
    $getInstalledInstanceParams = @{
        ServiceType = 'ReportingServices'
    }

    if ($PSBoundParameters.ContainsKey('InstanceName'))
    {
        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_GetSpecificInstance -f $InstanceName)

        $getInstalledInstanceParams.InstanceName = $InstanceName
    }
    else
    {
        Write-Verbose -Message $script:localizedData.Get_SqlDscRSSetupConfiguration_GetAllInstances
    }

    try
    {
        $instances = Get-SqlDscInstalledInstance @getInstalledInstanceParams -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if (-not $instances)
    {
        if ($PSBoundParameters.ContainsKey('InstanceName'))
        {
            Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_InstanceNotFound -f $InstanceName)
        }
        else
        {
            Write-Verbose -Message $script:localizedData.Get_SqlDscRSSetupConfiguration_NoInstancesFound
        }

        return
    }

    foreach ($instance in $instances)
    {
        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_ProcessingInstance -f $instance.InstanceName)
        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_FoundInstance -f $instance.InstanceName)

        try
        {
            $returnObject = Get-RSSetupInstance -Instance $instance -RegistryOnly:$RegistryOnly -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            continue
        }

        $reportingServicesInstances += $returnObject
    }

    return $reportingServicesInstances
}
