$script:sqlServerDscHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\SqlServerDsc.Common'
$script:resourceHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\DscResource.Common'

Import-Module -Name $script:sqlServerDscHelperModulePath
Import-Module -Name $script:resourceHelperModulePath

$script:localizedData = Get-LocalizedData -DefaultUICulture 'en-US'

# BEGIN TEMPORARY WINRM/CIM DIAGNOSTICS (#2524)
# Remove this helper and all Write-SqlRSDiagnosticTrace calls together.
function Write-SqlRSDiagnosticTrace
{
    param
    (
        [System.String]
        $Stage
    )

    Write-Verbose -Verbose -Message (
        '[WINRM-CIM][SqlRS] {0:o} pid={1} {2}' -f [System.DateTime]::UtcNow, $PID, $Stage
    )
}
# END TEMPORARY WINRM/CIM DIAGNOSTICS (#2524)

<#
    .SYNOPSIS
        Gets the SQL Reporting Services initialization status.

    .PARAMETER InstanceName
        Name of the SQL Server Reporting Services instance to be configured.

    .PARAMETER DatabaseServerName
        Name of the SQL Server to host the Reporting Service database.

    .PARAMETER DatabaseInstanceName
        Name of the SQL Server instance to host the Reporting Service database.

    .PARAMETER DatabaseName
        Name of the Reporting Services database.

    .PARAMETER Encrypt
        Specifies how encryption should be enforced. There are currently no
        difference between using `Mandatory` or `Strict`.
#>
function Get-TargetResource
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO', '', Justification = 'Neither command is needed for this function since it uses CIM methods when calling Get-SqlDscRSConfiguration')]
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseServerName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseInstanceName,

        [Parameter()]
        [System.String]
        $DatabaseName,

        [Parameter()]
        [ValidateSet('Mandatory', 'Optional', 'Strict')]
        [System.String]
        $Encrypt
    )

    Write-Verbose -Message (
        $script:localizedData.GetConfiguration -f $InstanceName
    )

    Write-SqlRSDiagnosticTrace -Stage 'Get.enter'

    $getTargetResourceResult = @{
        InstanceName                 = $InstanceName
        DatabaseServerName           = $DatabaseServerName
        DatabaseInstanceName         = $DatabaseInstanceName
        DatabaseName                 = $null
        ReportServerVirtualDirectory = $null
        ReportsVirtualDirectory      = $null
        ReportServerReservedUrl      = $null
        ReportsReservedUrl           = $null
        UseSsl                       = $false
        IsInitialized                = $false
        Encrypt                      = $Encrypt
    }

    Write-SqlRSDiagnosticTrace -Stage 'Get.Configuration.begin'
    $rsConfiguration = Get-SqlDscRSConfiguration -InstanceName $InstanceName -ErrorAction 'SilentlyContinue'
    Write-SqlRSDiagnosticTrace -Stage ('Get.Configuration.end present={0}' -f ($null -ne $rsConfiguration))

    if ($null -ne $rsConfiguration)
    {
        $getTargetResourceResult.DatabaseName = $rsConfiguration.DatabaseName

        if ($rsConfiguration.DatabaseServerName.Contains('\'))
        {
            $getTargetResourceResult.DatabaseServerName = $rsConfiguration.DatabaseServerName.Split('\')[0]
            $getTargetResourceResult.DatabaseInstanceName = $rsConfiguration.DatabaseServerName.Split('\')[1]
        }
        else
        {
            $getTargetResourceResult.DatabaseServerName = $rsConfiguration.DatabaseServerName
            $getTargetResourceResult.DatabaseInstanceName = 'MSSQLSERVER'
        }

        Write-SqlRSDiagnosticTrace -Stage 'Get.Initialization.begin'
        $isInitialized = $rsConfiguration | Test-SqlDscRSInitialized
        Write-SqlRSDiagnosticTrace -Stage ('Get.Initialization.end initialized={0}' -f [System.Boolean] $isInitialized)

        [System.Boolean] $getTargetResourceResult.IsInitialized = $isInitialized

        if ($isInitialized)
        {
            if ($rsConfiguration.SecureConnectionLevel)
            {
                $getTargetResourceResult.UseSsl = $true
            }
            else
            {
                $getTargetResourceResult.UseSsl = $false
            }

            $getTargetResourceResult.ReportServerVirtualDirectory = $rsConfiguration.VirtualDirectoryReportServer
            $getTargetResourceResult.ReportsVirtualDirectory = $rsConfiguration.VirtualDirectoryReportManager

            Write-SqlRSDiagnosticTrace -Stage 'Get.UrlReservation.begin'
            $reservedUrls = $rsConfiguration | Get-SqlDscRSUrlReservation -ErrorAction 'SilentlyContinue'
            Write-SqlRSDiagnosticTrace -Stage ('Get.UrlReservation.end present={0}' -f ($null -ne $reservedUrls))

            $reportServerReservedUrl = @()
            $reportsReservedUrl = @()

            Write-SqlRSDiagnosticTrace -Stage 'Get.SetupConfiguration.begin'
            $rsSetupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName $InstanceName -ErrorAction 'SilentlyContinue'
            Write-SqlRSDiagnosticTrace -Stage ('Get.SetupConfiguration.end present={0}' -f ($null -ne $rsSetupConfiguration))
            Write-SqlRSDiagnosticTrace -Stage 'Get.PortalName.begin'
            $reportsApplicationName = $rsSetupConfiguration | Get-SqlDscRSWebPortalApplicationName -ErrorAction 'SilentlyContinue'
            Write-SqlRSDiagnosticTrace -Stage 'Get.PortalName.end'

            for ($i = 0; $i -lt $reservedUrls.Application.Count; ++$i)
            {
                if ($reservedUrls.Application[$i] -eq 'ReportServerWebService')
                {
                    $reportServerReservedUrl += $reservedUrls.UrlString[$i]
                }

                if ($reservedUrls.Application[$i] -eq $reportsApplicationName)
                {
                    $reportsReservedUrl += $reservedUrls.UrlString[$i]
                }
            }

            $getTargetResourceResult.ReportServerReservedUrl = $reportServerReservedUrl
            $getTargetResourceResult.ReportsReservedUrl = $reportsReservedUrl
        }
        else
        {
            <#
                Make sure the value returned is false, if the value returned was
                either empty, $null or $false. Fix for issue #822.
            #>
            [System.Boolean] $getTargetResourceResult.IsInitialized = $false
        }
    }
    else
    {
        $errorMessage = $script:localizedData.ReportingServicesNotFound -f $InstanceName

        New-ObjectNotFoundException -Message $errorMessage
    }

    Write-SqlRSDiagnosticTrace -Stage ('Get.return initialized={0} ssl={1}' -f $getTargetResourceResult.IsInitialized, $getTargetResourceResult.UseSsl)

    return $getTargetResourceResult
}

<#
    .SYNOPSIS
        Initializes SQL Reporting Services.

    .PARAMETER InstanceName
        Name of the SQL Server Reporting Services instance to be configured.

    .PARAMETER DatabaseServerName
        Name of the SQL Server to host the Reporting Service database.

    .PARAMETER DatabaseInstanceName
        Name of the SQL Server instance to host the Reporting Service database.

    .PARAMETER DatabaseName
        Name of the Reporting Services database. If not specified, the resource
        derives the name from the Reporting Services version and instance name.

    .PARAMETER ReportServerVirtualDirectory
        Report Server Web Service virtual directory. Optional.

    .PARAMETER ReportsVirtualDirectory
        Report Manager/Report Web App virtual directory name. Optional.

    .PARAMETER ReportServerReservedUrl
        Report Server URL reservations. Optional. If not specified,
        'http://+:80' URL reservation will be used.

    .PARAMETER ReportsReservedUrl
        Report Manager/Report Web App URL reservations. Optional.
        If not specified, 'http://+:80' URL reservation will be used.

    .PARAMETER UseSsl
        If connections to the Reporting Services must use SSL. If this
        parameter is not assigned a value, the default is that Reporting
        Services does not use SSL.

    .PARAMETER SuppressRestart
        Reporting Services need to be restarted after initialization or
        settings change. If this parameter is set to $true, Reporting Services
        will not be restarted, even after initialization.

    .PARAMETER RestartTimeout
        The number of seconds to wait after restarting Reporting Services before
        continuing with configuration. This is useful on resource-constrained
        systems where the service may take longer to fully initialize. If not
        specified, no additional wait time is applied after service restart.

    .PARAMETER StatementTimeout
        Specifies the SQL timeout in seconds when creating or checking the
        Reporting Services databases. The shared SQL connection implementation
        uses this value for both connection establishment and query execution. Default
        600 seconds (10 minutes).

    .PARAMETER Encrypt
        Specifies how encryption should be enforced. There are currently no
        difference between using `Mandatory` or `Strict`.

    .NOTES
        To find out the parameter names for the methods in the class
        MSReportServer_ConfigurationSetting it's easy to list them using the
        following code. Example for listing

        ```
        $methodName = 'ReserveUrl'
        $instanceName = 'SQL2016'
        $sqlMajorVersion = '13'
        $getCimClassParameters = @{
            ClassName = 'MSReportServer_ConfigurationSetting'
            Namespace = "root\Microsoft\SQLServer\ReportServer\RS_$instanceName\v$sqlMajorVersion\Admin"
        }
        (Get-CimClass @getCimClassParameters).CimClassMethods[$methodName].Parameters
        ```

        Or run the following using the Get-SqlDscRSConfiguration command.

        ```
        $methodName = 'ReserveUrl'
        $instanceName = 'SQL2016'
        $rsConfiguration = Get-SqlDscRSConfiguration -InstanceName $InstanceName
        $rsConfiguration.CimClass.CimClassMethods[$methodName].Parameters
        ```

        SecureConnectionLevel (the parameter UseSsl):
        The SecureConnectionLevel value can be 0,1,2 or 3, but since
        SQL Server 2008 R2 this was changed. So we are just setting it to 0 (off)
        and 1 (on).

        "In SQL Server 2008 R2, SecureConnectionLevel is made an on/off
        switch, default value is 0. For any value greater than or equal
        to 1 passed through SetSecureConnectionLevel method API, SSL
        is considered on..."
        https://docs.microsoft.com/en-us/sql/reporting-services/wmi-provider-library-reference/configurationsetting-method-setsecureconnectionlevel
#>
function Set-TargetResource
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('AvoidThrowOutsideOfTry', '', Justification = 'Because the code throws based on an prior expression')]
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseServerName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseInstanceName,

        [Parameter()]
        [System.String]
        $DatabaseName,

        [Parameter()]
        [System.String]
        $ReportServerVirtualDirectory,

        [Parameter()]
        [System.String]
        $ReportsVirtualDirectory,

        [Parameter()]
        [System.String[]]
        $ReportServerReservedUrl,

        [Parameter()]
        [System.String[]]
        $ReportsReservedUrl,

        [Parameter()]
        [System.Boolean]
        $UseSsl,

        [Parameter()]
        [System.Boolean]
        $SuppressRestart,

        [Parameter()]
        [System.UInt32]
        $RestartTimeout,

        [Parameter()]
        [System.Int32]
        $StatementTimeout = 600,

        [Parameter()]
        [ValidateSet('Mandatory', 'Optional', 'Strict')]
        [System.String]
        $Encrypt
    )

    Write-SqlRSDiagnosticTrace -Stage ('Set.enter suppressRestart={0} restartTimeout={1} statementTimeout={2}' -f $SuppressRestart, $RestartTimeout, $StatementTimeout)
    $rsConfiguration = Get-SqlDscRSConfiguration -InstanceName $InstanceName -ErrorAction 'SilentlyContinue'
    Write-SqlRSDiagnosticTrace -Stage ('Set.Configuration.end present={0}' -f ($null -ne $rsConfiguration))

    if ($null -ne $rsConfiguration)
    {
        $rsSetupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName $InstanceName -ErrorAction 'SilentlyContinue'
        $sqlVersion = $rsSetupConfiguration | Get-SqlDscRSVersion -ErrorAction 'SilentlyContinue'
        $reportsApplicationName = $rsSetupConfiguration | Get-SqlDscRSWebPortalApplicationName -ErrorAction 'SilentlyContinue'

        if ($sqlVersion.Major -ge 14)
        {
            if ([System.String]::IsNullOrEmpty($ReportServerVirtualDirectory))
            {
                $ReportServerVirtualDirectory = 'ReportServer'
            }

            if ([System.String]::IsNullOrEmpty($ReportsVirtualDirectory))
            {
                $ReportsVirtualDirectory = 'Reports'
            }

            $reportingServicesServiceName = $rsConfiguration.ServiceName

            if ([System.String]::IsNullOrEmpty($reportingServicesServiceName))
            {
                $errorMessage = $script:localizedData.ServiceNameIsNullOrEmpty -f $InstanceName

                New-InvalidOperationException -Message $errorMessage
            }

            $defaultReportingServicesDatabaseName = 'ReportServer'
        }
        elseif ($InstanceName -eq 'MSSQLSERVER')
        {
            if ( [System.String]::IsNullOrEmpty($ReportServerVirtualDirectory) )
            {
                $ReportServerVirtualDirectory = 'ReportServer'
            }

            if ( [System.String]::IsNullOrEmpty($ReportsVirtualDirectory) )
            {
                $ReportsVirtualDirectory = 'Reports'
            }

            $reportingServicesServiceName = 'ReportServer'
            $defaultReportingServicesDatabaseName = 'ReportServer'
        }
        else
        {
            if ( [System.String]::IsNullOrEmpty($ReportServerVirtualDirectory) )
            {
                $ReportServerVirtualDirectory = "ReportServer_$InstanceName"
            }

            if ( [System.String]::IsNullOrEmpty($ReportsVirtualDirectory) )
            {
                $ReportsVirtualDirectory = "Reports_$InstanceName"
            }

            $reportingServicesServiceName = "ReportServer`$$InstanceName"
            $defaultReportingServicesDatabaseName = "ReportServer`$$InstanceName"
        }

        $reportingServicesDatabaseName = if ($PSBoundParameters.ContainsKey('DatabaseName'))
        {
            $DatabaseName
        }
        else
        {
            $defaultReportingServicesDatabaseName
        }

        # cSpell: ignore cimv2
        $wmiOperatingSystem = Get-CimInstance -ClassName Win32_OperatingSystem -Namespace 'root/cimv2' -ErrorAction SilentlyContinue
        if ( $null -eq $wmiOperatingSystem )
        {
            throw 'Unable to find WMI object Win32_OperatingSystem.'
        }

        $language = $wmiOperatingSystem.OSLanguage
        $restartReportingService = $false

        $isReportingServicesInitialized = $rsConfiguration | Test-SqlDscRSInitialized

        if ($isReportingServicesInitialized -and -not $PSBoundParameters.ContainsKey('DatabaseName'))
        {
            $reportingServicesDatabaseName = $rsConfiguration.DatabaseName
        }

        $databaseServerInstance = $DatabaseServerName

        if ($DatabaseInstanceName -ine 'MSSQLSERVER')
        {
            $databaseServerInstance += "\$DatabaseInstanceName"
        }

        $currentDatabaseServerInstance = $rsConfiguration.DatabaseServerName -replace '\\MSSQLSERVER$', ''
        $isDatabaseConnectionDifferent = $currentDatabaseServerInstance -ine $databaseServerInstance -or
            ($PSBoundParameters.ContainsKey('DatabaseName') -and $rsConfiguration.DatabaseName -cne $reportingServicesDatabaseName)

        if (-not $isReportingServicesInitialized -or $isDatabaseConnectionDifferent)
        {
            if ($isReportingServicesInitialized -and $rsConfiguration.DatabaseLogonType -ne 2)
            {
                New-InvalidOperationException -Message $script:localizedData.CatalogAuthenticationCannotBePreserved
            }

            Import-SqlDscPreferredModule

            $invokeSqlDscQueryParameters = @{
                ServerName       = $DatabaseServerName
                InstanceName     = $DatabaseInstanceName
                DatabaseName     = 'master'
                StatementTimeout = $StatementTimeout
                Force            = $true
                Verbose          = $VerbosePreference
                ErrorAction      = 'Stop'
            }

            if ($PSBoundParameters.ContainsKey('Encrypt') -and $Encrypt -ne 'Optional')
            {
                $invokeSqlDscQueryParameters.Encrypt = $true
            }

            $catalogState = Get-ReportServerCatalogState -DatabaseName $reportingServicesDatabaseName -SqlQueryParameters $invokeSqlDscQueryParameters
            $databaseExists = $catalogState.DatabaseExists
            $canViewAnyDatabase = $catalogState.CanViewAnyDatabase
            $isReportServerDatabase = $catalogState.IsReportServerDatabase

            if (-not $databaseExists -and -not $canViewAnyDatabase)
            {
                $errorMessage = $script:localizedData.DatabaseExistenceCannotBeDetermined -f @(
                    $reportingServicesDatabaseName
                    $DatabaseServerName
                    $DatabaseInstanceName
                )

                New-InvalidOperationException -Message $errorMessage
            }

            if ($databaseExists -and -not $isReportServerDatabase)
            {
                $errorMessage = $script:localizedData.ExistingDatabaseIsNotReportServerCatalog -f @(
                    $reportingServicesDatabaseName
                    $DatabaseServerName
                    $DatabaseInstanceName
                )

                New-InvalidOperationException -Message $errorMessage
            }

            Write-Verbose -Message "Initializing Reporting Services on $DatabaseServerName\$DatabaseInstanceName."

            # We will restart Reporting Services after initialization (unless SuppressRestart is set)
            $restartReportingService = $true

            # If no Report Server reserved URLs have been specified, use the default one.
            if (-not $isReportingServicesInitialized -and $null -eq $ReportServerReservedUrl)
            {
                $ReportServerReservedUrl = @('http://+:80')
            }

            # If no Report Manager/Report Web App reserved URLs have been specified, use the default one.
            if (-not $isReportingServicesInitialized -and $null -eq $ReportsReservedUrl)
            {
                $ReportsReservedUrl = @('http://+:80')
            }

            if (-not $isReportingServicesInitialized -and $rsConfiguration.VirtualDirectoryReportServer -ne $ReportServerVirtualDirectory)
            {
                Write-Verbose -Message "Setting report server virtual directory on $DatabaseServerName\$DatabaseInstanceName to '$ReportServerVirtualDirectory'."

                # cSpell: ignore Lcid
                $rsConfiguration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory $ReportServerVirtualDirectory -Lcid $language -Force -ErrorAction 'Stop'

                $ReportServerReservedUrl | ForEach-Object -Process {
                    Write-Verbose -Message "Adding report server URL reservation on $DatabaseServerName\$DatabaseInstanceName`: $_."

                    $rsConfiguration | Add-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }
            }

            if (-not $isReportingServicesInitialized -and $rsConfiguration.VirtualDirectoryReportManager -ne $ReportsVirtualDirectory)
            {
                Write-Verbose -Message "Setting reports virtual directory on $DatabaseServerName\$DatabaseInstanceName to '$ReportServerVirtualDirectory'."

                $rsConfiguration | Set-SqlDscRSVirtualDirectory -Application $reportsApplicationName -VirtualDirectory $ReportsVirtualDirectory -Lcid $language -Force -ErrorAction 'Stop'

                $ReportsReservedUrl | ForEach-Object -Process {
                    Write-Verbose -Message "Adding reports URL reservation on $DatabaseServerName\$DatabaseInstanceName`: $_."

                    $rsConfiguration | Add-SqlDscRSUrlReservation -Application $reportsApplicationName -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }
            }

            # The WindowsServiceIdentityActual property contains the actual account name actively used by the service.
            $reportingServicesServiceAccountUserName = $rsConfiguration.WindowsServiceIdentityActual

            Write-Verbose -Message "Generate database rights script on $DatabaseServerName\$DatabaseInstanceName for database '$reportingServicesDatabaseName' and user '$reportingServicesServiceAccountUserName'."

            $reportingServicesDatabaseRightsScript = $rsConfiguration | Request-SqlDscRSDatabaseRightsScript -DatabaseName $reportingServicesDatabaseName -UserName $reportingServicesServiceAccountUserName -ErrorAction 'Stop'

            if (-not $databaseExists)
            {
                if ($isReportingServicesInitialized)
                {
                    $errorMessage = $script:localizedData.CatalogMissingForInitializedServer -f @(
                        $reportingServicesDatabaseName
                        $DatabaseServerName
                        $DatabaseInstanceName
                    )

                    New-InvalidOperationException -Message $errorMessage
                }

                Write-Verbose -Message "Generate database creation script on $DatabaseServerName\$DatabaseInstanceName for database '$reportingServicesDatabaseName'."

                $reportingServicesDatabaseScript = $rsConfiguration | Request-SqlDscRSDatabaseScript -DatabaseName $reportingServicesDatabaseName -Lcid $language -ErrorAction 'Stop'

                try
                {
                    Invoke-SqlDscQuery @invokeSqlDscQueryParameters -Query $reportingServicesDatabaseScript
                    $databaseExists = $true
                }
                catch
                {
                    $databaseCreationError = $_

                    try
                    {
                        $catalogState = Get-ReportServerCatalogState -DatabaseName $reportingServicesDatabaseName -SqlQueryParameters $invokeSqlDscQueryParameters
                        $databaseExists = $catalogState.DatabaseExists
                        $isReportServerDatabase = $catalogState.IsReportServerDatabase
                    }
                    catch
                    {
                        throw $databaseCreationError
                    }

                    if (-not ($databaseExists -and $isReportServerDatabase))
                    {
                        throw $databaseCreationError
                    }

                    Write-Verbose -Message "Database '$reportingServicesDatabaseName' was created concurrently on $DatabaseServerName\$DatabaseInstanceName. Continuing with the existing report server catalog."
                }
            }

            Invoke-SqlDscQuery @invokeSqlDscQueryParameters -Query $reportingServicesDatabaseRightsScript

            Write-Verbose -Message "Set database connection on $DatabaseServerName\$DatabaseInstanceName to database '$reportingServicesDatabaseName'."

            $setSqlDscRSDatabaseConnectionParameters = @{
                ServerName   = $DatabaseServerName
                DatabaseName = $reportingServicesDatabaseName
                Type         = 'ServiceAccount'
                Force        = $true
                ErrorAction  = 'Stop'
            }

            if ($DatabaseInstanceName -ne 'MSSQLSERVER')
            {
                $setSqlDscRSDatabaseConnectionParameters.InstanceName = $DatabaseInstanceName
            }

            Write-SqlRSDiagnosticTrace -Stage 'Set.DatabaseConnection.begin'
            $rsConfiguration | Set-SqlDscRSDatabaseConnection @setSqlDscRSDatabaseConnectionParameters
            Write-SqlRSDiagnosticTrace -Stage 'Set.DatabaseConnection.end'

            if (-not $isReportingServicesInitialized -or -not $SuppressRestart)
            {
                <#
                    When initializing SSRS 2019, the call to InitializeReportServer
                    always fails, even if IsInitialized flag is $false.
                    It also seems that simply restarting SSRS at this point initializes
                    it.

                    This has since been change to always restart Reporting Services service
                    for all versions to initialize the Reporting Services. If still not
                    initialized after restart, the CIM method InitializeReportServer will
                    also run after.

                    Initial initialization ignores $SuppressRestart. Initialized connection
                    changes honor suppression and defer the restart to the caller.
                #>
                Write-Verbose -Message $script:localizedData.RestartToFinishInitialization

                Write-SqlRSDiagnosticTrace -Stage 'Set.RestartAfterInitialize.begin'
                Restart-SqlDscRSService -ServiceName $reportingServicesServiceName -WaitTime 30 -Force
                Write-SqlRSDiagnosticTrace -Stage 'Set.RestartAfterInitialize.end'

                <#
                    Wait for the service to be fully ready after restart before attempting
                    to get reporting services data or initialize. This is especially important
                    on resource-constrained systems where the service may take longer to
                    fully initialize (e.g., Windows Server 2025 in CI environments).
                #>
                if ($PSBoundParameters.ContainsKey('RestartTimeout'))
                {
                    Write-Verbose -Message ($script:localizedData.WaitingForServiceReady -f $RestartTimeout)
                    Start-Sleep -Seconds $RestartTimeout
                }

                $restartReportingService = $false

                # Refresh the configuration after restart
                $rsConfiguration = Get-SqlDscRSConfiguration -InstanceName $InstanceName -ErrorAction 'Stop'

                <#
                    Only execute InitializeReportServer if SetDatabaseConnection hasn't
                    initialized Reporting Services already. Otherwise, executing
                    InitializeReportServer will fail on SQL Server Standard and
                    lower editions.
                #>
                if (-not ($rsConfiguration | Test-SqlDscRSInitialized))
                {
                    if ($databaseExists)
                    {
                        $databaseInstallations = @($rsConfiguration | Get-SqlDscRSDatabaseInstallation -ErrorAction 'Stop')
                        $localInstallationId = $rsConfiguration.InstallationID.Trim('{}')

                        $localInstallation = $databaseInstallations |
                            Where-Object -FilterScript { $_.InstallationID.Trim('{}') -eq $localInstallationId } |
                            Select-Object -First 1

                        $initializedInstallation = $databaseInstallations |
                            Where-Object -FilterScript {
                                $_.InstallationID.Trim('{}') -ne $localInstallationId -and $_.IsInitialized
                            } |
                            Select-Object -First 1

                        if ($null -ne $localInstallation -and -not $localInstallation.IsInitialized -and $null -ne $initializedInstallation)
                        {
                            $errorMessage = $script:localizedData.ReportServerWaitingToJoin -f @(
                                $localInstallation.MachineName
                                $localInstallation.InstanceName
                                $initializedInstallation.MachineName
                                $initializedInstallation.InstanceName
                            )

                            New-InvalidOperationException -Message $errorMessage
                        }
                    }

                    Write-Verbose -Message "Did not help restarting the Reporting Services service, running the CIM method to initialize report server on $DatabaseServerName\$DatabaseInstanceName for instance ID '$($rsConfiguration.InstallationID)'."

                    <#
                        Add an additional wait before calling InitializeReportServer to give
                        the WMI provider more time to be fully ready. This is especially
                        important on resource-constrained systems.
                    #>
                    if ($PSBoundParameters.ContainsKey('RestartTimeout'))
                    {
                        Write-Verbose -Message ($script:localizedData.WaitingForServiceReady -f $RestartTimeout)
                        Start-Sleep -Seconds $RestartTimeout
                    }

                    $restartReportingService = $true

                    $rsConfiguration | Initialize-SqlDscRS -Force -ErrorAction 'Stop'
                }
                else
                {
                    Write-Verbose -Message "Reporting Services on $DatabaseServerName\$DatabaseInstanceName is initialized."
                }
            }

            if ( $PSBoundParameters.ContainsKey('UseSsl') -and $UseSsl -ne $rsConfiguration.SecureConnectionLevel )
            {
                Write-Verbose -Message "Changing value for using SSL to '$UseSsl'."

                $restartReportingService = $true

                if ($UseSsl)
                {
                    $rsConfiguration | Enable-SqlDscRsSecureConnection -Force -ErrorAction 'Stop'
                }
                else
                {
                    $rsConfiguration | Disable-SqlDscRsSecureConnection -Force -ErrorAction 'Stop'
                }
            }
        }

        if ($isReportingServicesInitialized)
        {
            $getTargetResourceParameters = @{
                InstanceName         = $InstanceName
                DatabaseServerName   = $DatabaseServerName
                DatabaseInstanceName = $DatabaseInstanceName
            }

            if ($PSBoundParameters.ContainsKey('DatabaseName'))
            {
                $getTargetResourceParameters.DatabaseName = $DatabaseName
            }

            $currentConfig = Get-TargetResource @getTargetResourceParameters

            <#
                SQL Server Reporting Services virtual directories (both
                Report Server and Report Manager/Report Web App) are a
                part of SQL Server Reporting Services URL reservations.

                The default SQL Server Reporting Services URL reservations are:
                http://+:80/ReportServer/ (for Report Server)
                and
                http://+:80/Reports/ (for Report Manager/Report Web App)

                You can get them by running 'netsh http show urlacl' from
                command line.

                In order to change a virtual directory, we first need to remove
                existing URL reservations, change the appropriate virtual directory
                setting and re-add URL reservations, which will then contain the
                new virtual directory.

                cSpell: ignore netsh urlacl
            #>

            if ( -not [System.String]::IsNullOrEmpty($ReportServerVirtualDirectory) -and ($ReportServerVirtualDirectory -ne $currentConfig.ReportServerVirtualDirectory) )
            {
                Write-Verbose -Message "Setting report server virtual directory on $DatabaseServerName\$DatabaseInstanceName to $ReportServerVirtualDirectory."

                $restartReportingService = $true

                $currentConfig.ReportServerReservedUrl | ForEach-Object -Process {
                    $rsConfiguration | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }

                $rsConfiguration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory $ReportServerVirtualDirectory -Lcid $language -Force -ErrorAction 'Stop'

                $currentConfig.ReportServerReservedUrl | ForEach-Object -Process {
                    $rsConfiguration | Add-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }
            }

            if ( -not [System.String]::IsNullOrEmpty($ReportsVirtualDirectory) -and ($ReportsVirtualDirectory -ne $currentConfig.ReportsVirtualDirectory) )
            {
                Write-Verbose -Message "Setting reports virtual directory on $DatabaseServerName\$DatabaseInstanceName to $ReportServerVirtualDirectory."

                $restartReportingService = $true

                $currentConfig.ReportsReservedUrl | ForEach-Object -Process {
                    $rsConfiguration | Remove-SqlDscRSUrlReservation -Application $reportsApplicationName -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }

                $rsConfiguration | Set-SqlDscRSVirtualDirectory -Application $reportsApplicationName -VirtualDirectory $ReportsVirtualDirectory -Lcid $language -Force -ErrorAction 'Stop'

                $currentConfig.ReportsReservedUrl | ForEach-Object -Process {
                    $rsConfiguration | Add-SqlDscRSUrlReservation -Application $reportsApplicationName -UrlString $_ -Lcid $language -Force -ErrorAction 'Stop'
                }
            }

            $compareParameters = @{
                ReferenceObject  = $currentConfig.ReportServerReservedUrl
                DifferenceObject = $ReportServerReservedUrl
            }

            if ( ($null -ne $ReportServerReservedUrl) -and ($null -ne (Compare-Object @compareParameters)) )
            {
                Write-Verbose -Message "Updating report server URL reservations on $DatabaseServerName\$DatabaseInstanceName."

                $restartReportingService = $true

                $rsConfiguration | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $ReportServerReservedUrl -Lcid $language -Force -ErrorAction 'Stop'
            }

            $compareParameters = @{
                ReferenceObject  = $currentConfig.ReportsReservedUrl
                DifferenceObject = $ReportsReservedUrl
            }

            if ( ($null -ne $ReportsReservedUrl) -and ($null -ne (Compare-Object @compareParameters)) )
            {
                Write-Verbose -Message "Updating reports URL reservations on $DatabaseServerName\$DatabaseInstanceName."

                $restartReportingService = $true

                $rsConfiguration | Set-SqlDscRSUrlReservation -Application $reportsApplicationName -UrlString $ReportsReservedUrl -Lcid $language -Force -ErrorAction 'Stop'
            }

            if ( $PSBoundParameters.ContainsKey('UseSsl') -and $UseSsl -ne $currentConfig.UseSsl )
            {
                Write-Verbose -Message "Changing value for using SSL to '$UseSsl'."

                $restartReportingService = $true

                if ($UseSsl)
                {
                    $rsConfiguration | Enable-SqlDscRsSecureConnection -Force -ErrorAction 'Stop'
                }
                else
                {
                    $rsConfiguration | Disable-SqlDscRsSecureConnection -Force -ErrorAction 'Stop'
                }
            }
        }

        if ( $restartReportingService -and $SuppressRestart )
        {
            Write-Warning -Message $script:localizedData.SuppressRestart
        }
        elseif ( $restartReportingService -and (-not $SuppressRestart) )
        {
            Write-Verbose -Message $script:localizedData.Restart
            Write-SqlRSDiagnosticTrace -Stage 'Set.RestartAfterChanges.begin'
            Restart-SqlDscRSService -ServiceName $reportingServicesServiceName -WaitTime 30 -Force
            Write-SqlRSDiagnosticTrace -Stage 'Set.RestartAfterChanges.end'

            <#
                Wait for the service to be fully ready after restart before attempting
                to test the configuration. This is especially important on resource-constrained
                systems where the service may take longer to fully initialize.
            #>
            if ($PSBoundParameters.ContainsKey('RestartTimeout'))
            {
                Write-Verbose -Message ($script:localizedData.WaitingForServiceReady -f $RestartTimeout)
                Start-Sleep -Seconds $RestartTimeout
            }
        }
    }

    Write-SqlRSDiagnosticTrace -Stage 'Set.Verify.begin'
    if ( -not (Test-TargetResource @PSBoundParameters) )
    {
        $errorMessage = $script:localizedData.TestFailedAfterSet
        New-InvalidResultException -Message $errorMessage
    }
}

<#
    .SYNOPSIS
        Tests the SQL Reporting Services initialization status.

    .PARAMETER InstanceName
        Name of the SQL Server Reporting Services instance to be configured.

    .PARAMETER DatabaseServerName
        Name of the SQL Server to host the Reporting Service database.

    .PARAMETER DatabaseInstanceName
        Name of the SQL Server instance to host the Reporting Service database.

    .PARAMETER DatabaseName
        Name of the Reporting Services database. If omitted, an initialized
        instance retains its current catalog; a new instance uses the derived default.

    .PARAMETER ReportServerVirtualDirectory
        Report Server Web Service virtual directory. Optional.

    .PARAMETER ReportsVirtualDirectory
        Report Manager/Report Web App virtual directory name. Optional.

    .PARAMETER ReportServerReservedUrl
        Report Server URL reservations. Optional. If not specified,
        http://+:80' URL reservation will be used.

    .PARAMETER ReportsReservedUrl
        Report Manager/Report Web App URL reservations. Optional.
        If not specified, 'http://+:80' URL reservation will be used.

    .PARAMETER UseSsl
        If connections to the Reporting Services must use SSL. If this
        parameter is not assigned a value, the default is that Reporting
        Services does not use SSL.

    .PARAMETER SuppressRestart
        Reporting Services need to be restarted after initialization or
        settings change. If this parameter is set to $true, Reporting Services
        will not be restarted, even after initialization.

    .PARAMETER RestartTimeout
        Not used in Test-TargetResource.

    .PARAMETER StatementTimeout
        Specifies the SQL connection and query timeout in seconds for catalog
        and metadata checks. Default 600 seconds (10 minutes).

    .PARAMETER Encrypt
        Specifies how encryption should be enforced. There are currently no
        difference between using `Mandatory` or `Strict`.
#>
function Test-TargetResource
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO', '', Justification = 'Neither command is needed for this function since it uses CIM methods implicitly when calling Get-TargetResource')]
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseServerName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseInstanceName,

        [Parameter()]
        [System.String]
        $DatabaseName,

        [Parameter()]
        [System.String]
        $ReportServerVirtualDirectory,

        [Parameter()]
        [System.String]
        $ReportsVirtualDirectory,

        [Parameter()]
        [System.String[]]
        $ReportServerReservedUrl,

        [Parameter()]
        [System.String[]]
        $ReportsReservedUrl,

        [Parameter()]
        [System.Boolean]
        $UseSsl,

        [Parameter()]
        [System.Boolean]
        $SuppressRestart,

        [Parameter()]
        [System.UInt32]
        $RestartTimeout,

        [Parameter()]
        [System.Int32]
        $StatementTimeout = 600,

        [Parameter()]
        [ValidateSet('Mandatory', 'Optional', 'Strict')]
        [System.String]
        $Encrypt
    )

    Write-SqlRSDiagnosticTrace -Stage ('Test.enter ps={0} sslBound={1} desiredSsl={2} statementTimeout={3}' -f $PSVersionTable.PSVersion, $PSBoundParameters.ContainsKey('UseSsl'), $UseSsl, $StatementTimeout)

    $result = $true

    $getTargetResourceParameters = @{
        InstanceName         = $InstanceName
        DatabaseServerName   = $DatabaseServerName
        DatabaseInstanceName = $DatabaseInstanceName
    }

    if ($PSBoundParameters.ContainsKey('Encrypt'))
    {
        $getTargetResourceParameters.Encrypt = $Encrypt
    }

    if ($PSBoundParameters.ContainsKey('DatabaseName'))
    {
        $getTargetResourceParameters.DatabaseName = $DatabaseName
    }

    Write-SqlRSDiagnosticTrace -Stage 'Test.GetTargetResource.begin'
    $currentConfig = Get-TargetResource @getTargetResourceParameters
    Write-SqlRSDiagnosticTrace -Stage ('Test.GetTargetResource.end initialized={0} actualSsl={1}' -f $currentConfig.IsInitialized, $currentConfig.UseSsl)

    if ($DatabaseServerName -ine $currentConfig.DatabaseServerName -or $DatabaseInstanceName -ine $currentConfig.DatabaseInstanceName)
    {
        Write-Verbose -Message ($script:localizedData.DatabaseEndpointMismatch -f $currentConfig.DatabaseServerName, $currentConfig.DatabaseInstanceName, $DatabaseServerName, $DatabaseInstanceName)
        $result = $false
    }

    if (-not $currentConfig.IsInitialized)
    {
        Write-Verbose -Message "Reporting services $DatabaseServerName\$DatabaseInstanceName are not initialized."
        $result = $false
    }

    $reportingServicesDatabaseName = $DatabaseName

    if (-not $PSBoundParameters.ContainsKey('DatabaseName') -and $currentConfig.IsInitialized)
    {
        $reportingServicesDatabaseName = $currentConfig.DatabaseName
    }
    elseif (-not $PSBoundParameters.ContainsKey('DatabaseName'))
    {
        $rsSetupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName $InstanceName -ErrorAction 'Stop'
        $sqlVersion = $rsSetupConfiguration | Get-SqlDscRSVersion -ErrorAction 'Stop'
        $reportingServicesDatabaseName = if ($sqlVersion.Major -ge 14 -or $InstanceName -ieq 'MSSQLSERVER')
        {
            'ReportServer'
        }
        else
        {
            "ReportServer`$$InstanceName"
        }
    }

    Write-SqlRSDiagnosticTrace -Stage 'Test.ImportPreferredModule.begin'
    Import-SqlDscPreferredModule
    Write-SqlRSDiagnosticTrace -Stage 'Test.ImportPreferredModule.end'

    $invokeSqlDscQueryParameters = @{
        ServerName       = $DatabaseServerName
        InstanceName     = $DatabaseInstanceName
        DatabaseName     = 'master'
        StatementTimeout = $StatementTimeout
        Force            = $true
        ErrorAction      = 'Stop'
    }

    if ($PSBoundParameters.ContainsKey('Encrypt') -and $Encrypt -ne 'Optional')
    {
        $invokeSqlDscQueryParameters.Encrypt = $true
    }

    Write-SqlRSDiagnosticTrace -Stage 'Test.CatalogState.begin'
    $catalogState = Get-ReportServerCatalogState -DatabaseName $reportingServicesDatabaseName -SqlQueryParameters $invokeSqlDscQueryParameters
    Write-SqlRSDiagnosticTrace -Stage ('Test.CatalogState.end exists={0} visible={1} markers={2}' -f $catalogState.DatabaseExists, $catalogState.CanViewAnyDatabase, $catalogState.IsReportServerDatabase)
    $databaseExists = $catalogState.DatabaseExists
    $canViewAnyDatabase = $catalogState.CanViewAnyDatabase

    if (-not $databaseExists)
    {
        if (-not $canViewAnyDatabase)
        {
            $errorMessage = $script:localizedData.DatabaseExistenceCannotBeDetermined -f @(
                $reportingServicesDatabaseName
                $DatabaseServerName
                $DatabaseInstanceName
            )

            New-InvalidOperationException -Message $errorMessage
        }

        if ($currentConfig.IsInitialized)
        {
            $errorMessage = $script:localizedData.CatalogMissingForInitializedServer -f @(
                $reportingServicesDatabaseName
                $DatabaseServerName
                $DatabaseInstanceName
            )

            New-InvalidOperationException -Message $errorMessage
        }

        $result = $false
    }

    if ($databaseExists -and -not $catalogState.IsReportServerDatabase)
    {
        $metadataQueryParameters = $invokeSqlDscQueryParameters.Clone()
        $metadataQueryParameters.DatabaseName = $reportingServicesDatabaseName
        Write-SqlRSDiagnosticTrace -Stage 'Test.CatalogViewPermission.begin'
        $metadataResult = Invoke-SqlDscQuery @metadataQueryParameters -Query "SELECT HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION') AS CanInspectCatalog;" -PassThru
        Write-SqlRSDiagnosticTrace -Stage 'Test.CatalogViewPermission.end'

        if (-not [System.Boolean] $metadataResult.Tables[0].Rows[0].CanInspectCatalog)
        {
            $errorMessage = $script:localizedData.CatalogMetadataNotVisible -f $reportingServicesDatabaseName
            New-InvalidOperationException -Message $errorMessage
        }

        $errorMessage = $script:localizedData.ExistingDatabaseIsNotReportServerCatalog -f @(
            $reportingServicesDatabaseName
            $DatabaseServerName
            $DatabaseInstanceName
        )
        New-InvalidOperationException -Message $errorMessage
    }

    if ($reportingServicesDatabaseName -cne $currentConfig.DatabaseName)
    {
        Write-Verbose -Message ($script:localizedData.DatabaseNameMismatch -f $currentConfig.DatabaseName, $reportingServicesDatabaseName)
        $result = $false
    }

    if (-not [System.String]::IsNullOrEmpty($ReportServerVirtualDirectory) -and ($ReportServerVirtualDirectory -ne $currentConfig.ReportServerVirtualDirectory))
    {
        Write-Verbose -Message "Report server virtual directory on $DatabaseServerName\$DatabaseInstanceName is $($currentConfig.ReportServerVirtualDir), should be $ReportServerVirtualDirectory."
        $result = $false
    }

    if (-not [System.String]::IsNullOrEmpty($ReportsVirtualDirectory) -and ($ReportsVirtualDirectory -ne $currentConfig.ReportsVirtualDirectory))
    {
        Write-Verbose -Message "Reports virtual directory on $DatabaseServerName\$DatabaseInstanceName is $($currentConfig.ReportsVirtualDir), should be $ReportsVirtualDirectory."
        $result = $false
    }

    if ($PSBoundParameters.ContainsKey('ReportServerReservedUrl'))
    {
        if ($null -eq $currentConfig.ReportServerReservedUrl)
        {
            Write-Verbose -Message "Report server reserved URLs on $DatabaseServerName\$DatabaseInstanceName are missing, should be $($ReportServerReservedUrl -join ', ')."
            $result = $false
        }
        else
        {
            $compareParameters = @{
                ReferenceObject  = $currentConfig.ReportServerReservedUrl
                DifferenceObject = $ReportServerReservedUrl
            }

            if ($null -ne (Compare-Object @compareParameters))
            {
                Write-Verbose -Message "Report server reserved URLs on $DatabaseServerName\$DatabaseInstanceName are $($currentConfig.ReportServerReservedUrl -join ', '), should be $($ReportServerReservedUrl -join ', ')."
                $result = $false
            }
        }
    }

    if ($PSBoundParameters.ContainsKey('ReportsReservedUrl'))
    {
        if ($null -eq $currentConfig.ReportsReservedUrl)
        {
            Write-Verbose -Message "Reports reserved URLs on $DatabaseServerName\$DatabaseInstanceName are missing, should be $($ReportsReservedUrl -join ', ')."
            $result = $false
        }
        else
        {
            $compareParameters = @{
                ReferenceObject  = $currentConfig.ReportsReservedUrl
                DifferenceObject = $ReportsReservedUrl
            }

            if ($null -ne (Compare-Object @compareParameters))
            {
                Write-Verbose -Message "Reports reserved URLs on $DatabaseServerName\$DatabaseInstanceName are $($currentConfig.ReportsReservedUrl -join ', ')), should be $($ReportsReservedUrl -join ', ')."
                $result = $false
            }
        }
    }

    if ($PSBoundParameters.ContainsKey('UseSsl') -and $UseSsl -ne $currentConfig.UseSsl)
    {
        Write-Verbose -Message "The value for using SSL are not in desired state. Should be '$UseSsl', but was '$($currentConfig.UseSsl)'."
        $result = $false
    }

    Write-SqlRSDiagnosticTrace -Stage ('Test.return compliant={0}' -f $result)
    $result
}

<#
    .SYNOPSIS
        Gets database existence, visibility, and Reporting Services catalog markers.

    .PARAMETER DatabaseName
        Name of the Reporting Services catalog to inspect.

    .PARAMETER SqlQueryParameters
        Connection and execution parameters for Invoke-SqlDscQuery, including the
        master database, statement timeout, and optional encryption setting.
#>
function Get-ReportServerCatalogState
{
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseName,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $SqlQueryParameters
    )

    $escapedDatabaseName = $DatabaseName.Replace("'", "''")
    $databaseExistsQuery = "SELECT CASE WHEN DB_ID(N'$escapedDatabaseName') IS NULL THEN 0 ELSE 1 END AS DatabaseExists, CASE WHEN HAS_PERMS_BY_NAME(NULL, NULL, 'VIEW ANY DATABASE') = 1 OR HAS_PERMS_BY_NAME(NULL, NULL, 'ALTER ANY DATABASE') = 1 THEN 1 ELSE 0 END AS CanViewAnyDatabase, CASE WHEN OBJECT_ID(QUOTENAME(N'$escapedDatabaseName') + N'.dbo.ConfigurationInfo', N'U') IS NOT NULL AND OBJECT_ID(QUOTENAME(N'$escapedDatabaseName') + N'.dbo.Catalog', N'U') IS NOT NULL THEN 1 ELSE 0 END AS IsReportServerDatabase;"
    Write-SqlRSDiagnosticTrace -Stage 'Catalog.Query.begin'
    $databaseExistsResult = Invoke-SqlDscQuery @SqlQueryParameters -Query $databaseExistsQuery -PassThru
    Write-SqlRSDiagnosticTrace -Stage 'Catalog.Query.end'

    return @{
        DatabaseExists         = [System.Boolean] $databaseExistsResult.Tables[0].Rows[0].DatabaseExists
        CanViewAnyDatabase     = [System.Boolean] $databaseExistsResult.Tables[0].Rows[0].CanViewAnyDatabase
        IsReportServerDatabase = [System.Boolean] $databaseExistsResult.Tables[0].Rows[0].IsReportServerDatabase
    }
}
