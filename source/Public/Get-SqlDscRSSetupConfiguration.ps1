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

    .PARAMETER Property
        Specify one or more property names. The command returns only the selected
        properties in the order you specify. Include InstanceName to identify
        each instance. If you omit this parameter, you get all properties.

        The command reads only the settings it needs. It reads CurrentVersion
        to find the CIM provider for EditionID, EditionName, and
        IsSharePointIntegrated. Use RegistryOnly to skip that query.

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

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'ErrorDumpDirectory'

        Get the log folder without reading other setup settings.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -Property 'InstanceName', 'InstallFolder', 'EditionName'

        Get the name, installation folder, and edition of each instance.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -Property 'InstanceName', 'CurrentVersion' -RegistryOnly

        Get the name and version of each instance from the registry.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'InstallFolder', 'EditionID' -RegistryOnly

        Get the installation folder. EditionID is null because RegistryOnly
        skips the CIM query.

    .INPUTS
        None.

    .OUTPUTS
        `PSCustomObject[]`

        Returns one setup object per matching instance. Each object contains
        all setup properties or only the properties that you select.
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
        $RegistryOnly,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [ValidateSet(
            'InstanceName', 'InstallFolder', 'ServiceName', 'ErrorDumpDirectory',
            'CurrentVersion', 'CustomerFeedback', 'EnableErrorReporting', 'ProductVersion',
            'VirtualRootServer', 'ConfigFilePath', 'EditionID', 'EditionName',
            'IsSharePointIntegrated', 'InstanceId'
        )]
        [System.String[]]
        $Property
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

    $registryValues = [ordered] @{
        Setup = [ordered] @{
            InstallFolder     = 'InstallRootDirectory'
            ServiceName       = 'ServiceName'
            VirtualRootServer = 'RSVirtualRootServer'
            ConfigFilePath    = 'RsConfigFilePath'
        }
        CPE = [ordered] @{
            ErrorDumpDirectory   = 'ErrorDumpDir'
            CustomerFeedback     = 'CustomerFeedback'
            EnableErrorReporting = 'EnableErrorReporting'
        }
        'MSSQLServer\CurrentVersion' = [ordered] @{
            ProductVersion = 'ProductVersion'
        }
    }

    $queryCim = -not $RegistryOnly -and (
        -not $Property -or 'EditionID' -in $Property -or
        'EditionName' -in $Property -or 'IsSharePointIntegrated' -in $Property
    )

    $readVersion = $queryCim -or -not $Property -or 'CurrentVersion' -in $Property

    foreach ($instance in $instances)
    {
        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_ProcessingInstance -f $instance.InstanceName)
        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSSetupConfiguration_FoundInstance -f $instance.InstanceName)

        try
        {
            $settings = [ordered] @{
                InstanceName           = $instance.InstanceName
                InstallFolder          = $null
                ServiceName            = $null
                ErrorDumpDirectory     = $null
                CurrentVersion         = $null
                CustomerFeedback       = $null
                EnableErrorReporting   = $null
                ProductVersion         = $null
                VirtualRootServer      = $null
                ConfigFilePath         = $null
                EditionID              = $null
                EditionName            = $null
                IsSharePointIntegrated = $null
                InstanceId             = $instance.InstanceId
            }

            $instancePath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}' -f $instance.InstanceId

            foreach ($subkey in $registryValues.Keys)
            {
                $path = "$instancePath\$subkey"

                foreach ($name in $registryValues[$subkey].Keys)
                {
                    if ($Property -and $name -notin $Property)
                    {
                        continue
                    }

                    $valueName = $registryValues[$subkey][$name]
                    $settings[$name] = Get-RegistryPropertyValue -Path $path -Name $valueName -AllowMissing -ErrorAction 'Stop'

                    # SQL Server 2016 and earlier use SQLPath instead of InstallRootDirectory.
                    if ($name -eq 'InstallFolder' -and $null -eq $settings.InstallFolder)
                    {
                        $folder = Get-RegistryPropertyValue -Path $path -Name 'SQLPath' -AllowMissing -ErrorAction 'Stop'

                        if ($null -ne $folder -and $folder -notmatch '^[A-Za-z]:\\?$')
                        {
                            $folder = $folder.TrimEnd('\')
                        }

                        $settings.InstallFolder = $folder
                    }
                }
            }

            $version = $null

            if ($readVersion)
            {
                $version = Get-SqlDscRSVersion -InstanceId $instance.InstanceId -AllowMissing -ErrorAction 'Stop'

                if ($null -ne $version)
                {
                    $settings.CurrentVersion = $version.ToString()
                }
            }

            if ($queryCim -and $null -ne $version)
            {
                $getCimInstanceParameters = @{
                    Filter      = "InstanceId='{0}'" -f $instance.InstanceId
                    Namespace   = 'root\Microsoft\SqlServer\ReportServer\RS_{0}\v{1}' -f $instance.InstanceName, $version.Major
                    ClassName   = 'MSReportServer_Instance'
                    ErrorAction = 'Stop'
                }

                $reportServer = Get-CimInstance @getCimInstanceParameters

                if ($reportServer)
                {
                    $settings.EditionID = $reportServer.EditionID
                    $settings.EditionName = $reportServer.EditionName
                    $settings.IsSharePointIntegrated = $reportServer.IsSharePointIntegrated
                }
            }

            $returnObject = [PSCustomObject] $settings

            if ($Property)
            {
                $selectedProperties = [ordered] @{}

                foreach ($name in $Property)
                {
                    $member = $returnObject.PSObject.Properties[$name]
                    $selectedProperties[$member.Name] = $member.Value
                }

                $returnObject = [PSCustomObject] $selectedProperties
            }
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
