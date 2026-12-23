<#
    .SYNOPSIS
        Gets setup information for a single Reporting Services instance.

    .DESCRIPTION
        Looks up an instance registration and reads its setup information. If a
        property is specified, the function reads only the registry or CIM values
        that provide that property. A missing registration returns no object.

    .PARAMETER InstanceName
        Specifies the name of the instance to look up in the registry.

    .PARAMETER Instance
        Specifies an instance registration returned by `Get-SqlDscInstalledInstance`.

    .PARAMETER Property
        Specifies the setup property to read for the named instance.

    .PARAMETER RegistryOnly
        Skips the CIM query for an instance registration supplied by the caller.

    .EXAMPLE
        Get-RSSetupInstance -InstanceName 'SSRS' -Property 'CurrentVersion'

        Reads the current version of the registered SSRS instance.

    .EXAMPLE
        Get-RSSetupInstance -Instance $instance -RegistryOnly

        Reads the registry settings for the specified instance registration.

    .INPUTS
        None.

    .OUTPUTS
        `PSCustomObject`

        The instance identity and setup information requested by the caller.
#>
function Get-RSSetupInstance
{
    [CmdletBinding(DefaultParameterSetName = 'ByInstanceName')]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceName')]
        [AllowEmptyString()]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstance')]
        [System.Object]
        $Instance,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceName')]
        [ValidateSet('InstallFolder', 'ErrorDumpDirectory', 'ConfigFilePath', 'CurrentVersion', 'ProductVersion', 'EditionID')]
        [System.String]
        $Property,

        [Parameter(ParameterSetName = 'ByInstance')]
        [System.Management.Automation.SwitchParameter]
        $RegistryOnly
    )

    if ($PSCmdlet.ParameterSetName -eq 'ByInstanceName')
    {
        try
        {
            $Instance = Get-SqlDscInstalledInstance -InstanceName $InstanceName -ServiceType 'ReportingServices' -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if (-not $Instance)
        {
            return
        }
    }

    $propertyValues = @{
        InstallFolder      = @('InstallRootDirectory', 'SQLPath')
        ErrorDumpDirectory = 'ErrorDumpDir'
        ConfigFilePath     = 'RsConfigFilePath'
        CurrentVersion     = 'CurrentVersion'
        ProductVersion     = 'ProductVersion'
        EditionID          = 'CurrentVersion'
    }

    $registryValues = [ordered] @{
        Setup                        = @('InstallRootDirectory', 'SQLPath', 'ServiceName', 'RSVirtualRootServer', 'RsConfigFilePath')
        CPE                          = @('ErrorDumpDir', 'CustomerFeedback', 'EnableErrorReporting')
        'MSSQLServer\CurrentVersion' = @('CurrentVersion', 'ProductVersion')
    }

    try
    {
        $settings = @{}
        $getEdition = -not $RegistryOnly.IsPresent -and (-not $Property -or $Property -eq 'EditionID')
        $instancePath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}' -f $Instance.InstanceId

        foreach ($subkey in $registryValues.Keys)
        {
            $path = "$instancePath\$subkey"

            foreach ($name in $registryValues[$subkey])
            {
                if ($Property -and $name -notin $propertyValues[$Property])
                {
                    continue
                }

                # SQL Server 2016 and earlier use SQLPath instead of InstallRootDirectory.
                if ($name -eq 'SQLPath' -and $null -ne $settings['InstallRootDirectory'])
                {
                    continue
                }

                $settings[$name] = Get-RegistryPropertyValue -Path $path -Name $name -AllowMissing -ErrorAction 'Stop'
            }
        }

        $installFolder = $settings['InstallRootDirectory']

        if ($null -eq $installFolder -and $null -ne $settings['SQLPath'])
        {
            $installFolder = $settings['SQLPath']

            if ($installFolder -notmatch '^[A-Za-z]:\\?$')
            {
                $installFolder = $installFolder.TrimEnd('\')
            }
        }

        $returnObject = [PSCustomObject] @{
            InstanceName           = $Instance.InstanceName
            InstallFolder          = $installFolder
            ServiceName            = $settings['ServiceName']
            ErrorDumpDirectory     = $settings['ErrorDumpDir']
            CurrentVersion         = $settings['CurrentVersion']
            CustomerFeedback       = $settings['CustomerFeedback']
            EnableErrorReporting   = $settings['EnableErrorReporting']
            ProductVersion         = $settings['ProductVersion']
            VirtualRootServer      = $settings['RSVirtualRootServer']
            ConfigFilePath         = $settings['RsConfigFilePath']
            EditionID              = $null
            EditionName            = $null
            IsSharePointIntegrated = $null
            InstanceId             = $Instance.InstanceId
        }

        if ($getEdition -and -not [System.String]::IsNullOrEmpty($returnObject.CurrentVersion))
        {
            $reportServerCurrentVersion = [System.Version] $returnObject.CurrentVersion

            # Get values from MSReportServer_Instance
            $getCimInstanceParameters = @{
                Filter = "InstanceId='{0}'" -f $returnObject.InstanceId
                Namespace = 'root\Microsoft\SqlServer\ReportServer\RS_{0}\v{1}' -f $Instance.InstanceName, $reportServerCurrentVersion.Major
                ClassName = 'MSReportServer_Instance'
                ErrorAction = 'Stop'
            }
            $msReportServerInstance = Get-CimInstance @getCimInstanceParameters
            if ($msReportServerInstance)
            {
                $returnObject.EditionID = $msReportServerInstance.EditionID
                $returnObject.EditionName = $msReportServerInstance.EditionName
                $returnObject.IsSharePointIntegrated = $msReportServerInstance.IsSharePointIntegrated
                $returnObject.InstanceId = $msReportServerInstance.InstanceId
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    return $returnObject
}
