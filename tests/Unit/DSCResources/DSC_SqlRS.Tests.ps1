<#
    .SYNOPSIS
        Unit test for DSC_SqlRS DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $incompleteInstallations = @(
        @{
            MockRegistryState = 'the instance is not registered'
            MockSetup         = $null
        }
        @{
            MockRegistryState = 'the instance is registered without CurrentVersion'
            MockSetup         = [PSCustomObject] @{
                InstanceName   = 'SSRS'
                CurrentVersion = $null
            }
        }
    )
}

BeforeAll {
    $dscResourceName = 'DSC_SqlRS'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlRS command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-TargetResource'
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' -Tag 'Set' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' -Tag 'Test' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }
}

Describe 'SqlRS\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        $mockNamedInstanceName = 'INSTANCE'
        $mockDefaultInstanceName = 'MSSQLSERVER'
        $mockReportingServicesDatabaseServerName = 'SERVER'
        $mockReportingServicesDatabaseNamedInstanceName = $mockNamedInstanceName
        $mockReportingServicesDatabaseDefaultInstanceName = $mockDefaultInstanceName
        $mockReportingServicesDatabaseName = 'ReportServer_Custom'

        $mockReportsApplicationName = 'ReportServerWebApp'
        $mockReportServerApplicationName = 'ReportServerWebService'
        $mockReportsApplicationUrl = 'http://+:80'
        $mockReportServerApplicationUrl = 'http://+:80'
        $mockVirtualDirectoryReportManagerName = 'Reports_SQL2016'
        $mockVirtualDirectoryReportServerName = 'ReportServer_SQL2016'
        $mockReportingServicesServiceName = 'SQLServerReportingServices'

        $mockInvokeRsCimMethod_ListReservedUrls = {
            return New-Object -TypeName Object |
                Add-Member -MemberType ScriptProperty -Name 'Application' -Value {
                return @(
                    $mockDynamicReportServerApplicationName,
                    $mockDynamicReportsApplicationName
                )
            } -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'UrlString' -Value {
                return @(
                    $mockDynamicReportServerApplicationUrlString,
                    $mockDynamicReportsApplicationUrlString
                )
            } -PassThru -Force
        }

        $mockGetCimInstance_ConfigurationSetting_NamedInstance = {
            return @(
                (
                    New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                        'MSReportServer_ConfigurationSetting'
                        'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v13/Admin'
                    ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'DatabaseName' -Value $mockReportingServicesDatabaseName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $mockDynamicIsInitialized -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockNamedInstanceName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value $mockVirtualDirectoryReportServerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value $mockVirtualDirectoryReportManagerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $mockDynamicSecureConnectionLevel -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $mockReportingServicesServiceName -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'WindowsServiceIdentityActual' -Value 'NT SERVICE\SQLServerReportingServices' -PassThru -Force
                ),
                (
                    # Array is a regression test for issue #819.
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $true -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value 'DummyInstance' -PassThru -Force
                )
            )
        }

        $mockGetCimInstance_ConfigurationSetting_DefaultInstance = {
            return New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                'MSReportServer_ConfigurationSetting'
                'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v13/Admin'
            ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName" -PassThru |
                Add-Member -MemberType NoteProperty -Name 'DatabaseName' -Value $mockReportingServicesDatabaseName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $false -PassThru |
                Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockDefaultInstanceName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value '' -PassThru |
                Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value '' -PassThru -Force |
                Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $mockDynamicSecureConnectionLevel -PassThru -Force |
                Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $mockReportingServicesServiceName -PassThru -Force
        }

        Mock -CommandName Get-SqlDscRSUrlReservation -MockWith $mockInvokeRsCimMethod_ListReservedUrls

        InModuleScope -ScriptBlock {
            $script:mockNamedInstanceName = 'INSTANCE'
            $script:mockReportingServicesDatabaseServerName = 'SERVER'
            $script:mockReportingServicesDatabaseNamedInstanceName = $mockNamedInstanceName

            $script:mockDefaultParameters = @{
                InstanceName         = $mockNamedInstanceName
                DatabaseServerName   = $mockReportingServicesDatabaseServerName
                DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                Encrypt              = 'Optional'
            }
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
            }

            Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                return 'ReportServerWebApp'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName   = $mockNamedInstanceName
                    CurrentVersion = '13.0.0.0'
                }
            }

            $mockDynamicReportServerApplicationName = $mockReportServerApplicationName
            $mockDynamicReportsApplicationName = $mockReportsApplicationName
            $mockDynamicReportsApplicationUrlString = $mockReportsApplicationUrl
            $mockDynamicReportServerApplicationUrlString = $mockReportServerApplicationUrl

            $mockDynamicIsInitialized = $true
        }

        AfterAll {
            # Setting the value back to the default.
            $mockDynamicSecureConnectionLevel = 0
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $resultGetTargetResource = Get-TargetResource @mockDefaultParameters

                $resultGetTargetResource.InstanceName | Should-Be $mockNamedInstanceName
                $resultGetTargetResource.DatabaseServerName | Should-Be $mockReportingServicesDatabaseServerName
                $resultGetTargetResource.DatabaseInstanceName | Should-Be $mockReportingServicesDatabaseNamedInstanceName
                $resultGetTargetResource.DatabaseName | Should-Be 'ReportServer_Custom'
                $resultGetTargetResource.Encrypt | Should-Be 'Optional'
                $resultGetTargetResource | Should-HaveType ([System.Collections.Hashtable])
            }

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                $RegistryOnly
            }
        }

        It 'Should return the the state as initialized' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockReportsApplicationUrl = 'http://+:80'
                $mockReportServerApplicationUrl = 'http://+:80'
                $mockVirtualDirectoryReportManagerName = 'Reports_SQL2016'
                $mockVirtualDirectoryReportServerName = 'ReportServer_SQL2016'

                $resultGetTargetResource = Get-TargetResource @mockDefaultParameters

                $resultGetTargetResource.IsInitialized | Should-BeTrue
                $resultGetTargetResource.ReportServerVirtualDirectory | Should-Be $mockVirtualDirectoryReportServerName
                $resultGetTargetResource.ReportsVirtualDirectory | Should-Be $mockVirtualDirectoryReportManagerName
                $resultGetTargetResource.ReportServerReservedUrl | Should-Be $mockReportServerApplicationUrl
                $resultGetTargetResource.ReportsReservedUrl | Should-Be $mockReportsApplicationUrl
                $resultGetTargetResource.UseSsl | Should-BeFalse
            }

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Scope It -Times 1
        }

        Context 'When SSL is not used' {
            BeforeAll {
                $mockDynamicSecureConnectionLevel = 0 # Do not use SSL
            }

            It 'Should return the the state as initialized' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultGetTargetResource = Get-TargetResource @mockDefaultParameters

                    $resultGetTargetResource.UseSsl | Should-BeFalse
                }
            }
        }

        Context 'When SSL is used' {
            BeforeAll {
                $mockDynamicSecureConnectionLevel = 1 # Use SSL
            }

            It 'Should return the the state as initialized' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultGetTargetResource = Get-TargetResource @mockDefaultParameters

                    $resultGetTargetResource.UseSsl | Should-BeTrue
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return (& $mockGetCimInstance_ConfigurationSetting_DefaultInstance)[0]
            }

            Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                return 'ReportServerWebApp'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName   = $mockDefaultInstanceName
                    CurrentVersion = '13.0.0.0'
                }
            }

            InModuleScope -ScriptBlock {
                $script:mockDefaultInstanceName = 'MSSQLSERVER'

                $script:testParameters = $mockDefaultParameters.Clone()
                $script:testParameters['InstanceName'] = $mockDefaultInstanceName
            }

            $mockDynamicIsInitialized = $false
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockReportingServicesDatabaseServerName = 'SERVER'
                $mockReportingServicesDatabaseDefaultInstanceName = $mockDefaultInstanceName

                $resultGetTargetResource = Get-TargetResource @testParameters

                $resultGetTargetResource.InstanceName | Should-Be $mockDefaultInstanceName
                $resultGetTargetResource.DatabaseServerName | Should-Be $mockReportingServicesDatabaseServerName
                $resultGetTargetResource.DatabaseInstanceName | Should-Be $mockReportingServicesDatabaseDefaultInstanceName
                $resultGetTargetResource.DatabaseName | Should-Be 'ReportServer_Custom'
                $resultGetTargetResource | Should-HaveType ([System.Collections.Hashtable])
            }
        }

        It 'Should return the state as not initialized' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $resultGetTargetResource = Get-TargetResource @testParameters

                $resultGetTargetResource.IsInitialized | Should-BeFalse
                $resultGetTargetResource.ReportServerVirtualDirectory | Should-BeFalsy
                $resultGetTargetResource.ReportsVirtualDirectory | Should-BeFalsy
                $resultGetTargetResource.ReportServerReservedUrl | Should-BeFalsy
                $resultGetTargetResource.ReportsReservedUrl | Should-BeFalsy
            }

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Scope It -Times 0
        }

        # Regression test for issue #822.
        Context 'When Reporting Services has not been initialized (IsInitialized returns $null)' {
            BeforeAll {
                $mockDynamicIsInitialized = $null
            }

            It 'Should return the state as not initialized' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultGetTargetResource = Get-TargetResource @testParameters

                    $resultGetTargetResource.IsInitialized | Should-BeFalse
                }
            }
        }

        # Regression test for issue #822.
        Context 'When Reporting Services has not been initialized (IsInitialized returns empty string)' {
            BeforeAll {
                $mockDynamicIsInitialized = ''
            }

            It 'Should return the state as not initialized' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultGetTargetResource = Get-TargetResource @testParameters

                    $resultGetTargetResource.IsInitialized | Should-BeFalse
                }
            }
        }
    }

    Context 'When the registry cannot supply the version for the web portal' -Tag 'RegistryOnly' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject] @{
                    DatabaseServerName = 'SERVER'
                    IsInitialized      = $true
                }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Registry unavailable'
            }

            Mock -CommandName Get-SqlDscRSWebPortalApplicationName
        }

        It 'Should stop before selecting the web portal application' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage '*Registry unavailable*'
            }

            Should-NotInvoke -CommandName Get-SqlDscRSWebPortalApplicationName
        }
    }

    Context 'When <MockRegistryState>' -Tag 'RegistryOnly' -ForEach $incompleteInstallations {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith { $mockSetup }
            Mock -CommandName Get-SqlDscRSConfiguration
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return the uninitialized state without querying CIM' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $currentState = Get-TargetResource @mockDefaultParameters

                $currentState.InstanceName | Should-Be $mockDefaultParameters.InstanceName
                $currentState.IsInitialized | Should-BeFalse
                $currentState.DatabaseName | Should-BeNull
            }

            Should-NotInvoke -CommandName Get-SqlDscRSConfiguration
            Should-NotInvoke -CommandName Get-SqlDscRSVersion
        }
    }

    Context 'When the installed instance cannot supply its configuration' -Tag 'RegistryOnly' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{ CurrentVersion = '16.0.0.0' }
            }

            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                throw 'Configuration unavailable'
            }
        }

        It 'Should propagate the configuration error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage '*Configuration unavailable*'
            }

            Should-Invoke -CommandName Get-SqlDscRSConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                $Version -eq 16
            }
        }
    }
}

Describe 'SqlRS\Set-TargetResource' -Tag 'Set' {
    BeforeDiscovery {
        $sqlVersions = @(
            @{
                TestCaseVersionName = "SQL Server Reporting Services 2016"
                TestCaseVersion = 13
            }
            @{
                TestCaseVersionName = "SQL Server Reporting Services 2017"
                TestCaseVersion = 14
            }
            @{
                TestCaseVersionName = "SQL Server Reporting Services 2019"
                TestCaseVersion = 15
            }
        )
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            # Inject a stub in the module scope to support testing cross-plattform
            function script:Get-CimInstance
            {
                [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('DscResource.AnalyzerRules\Measure-ParameterBlockParameterAttribute', '', Justification='The stub cannot use [Parameter()].')]
                param
                (
                    $ClassName
                )

                return
            }
        }

        $mockNamedInstanceName = 'INSTANCE'
        $mockDefaultInstanceName = 'MSSQLSERVER'
        $mockReportingServicesDatabaseServerName = 'SERVER'
        $mockReportingServicesDatabaseNamedInstanceName = $mockNamedInstanceName
        $mockReportingServicesDatabaseDefaultInstanceName = $mockDefaultInstanceName

        $mockReportsApplicationName = 'ReportServerWebApp'
        $mockReportsApplicationNameLegacy = 'ReportManager'
        $mockReportServerApplicationName = 'ReportServerWebService'
        $mockReportsApplicationUrl = 'http://+:80'
        $mockReportServerApplicationUrl = 'http://+:80'
        $mockVirtualDirectoryReportManagerName = 'Reports_SQL2016'
        $mockVirtualDirectoryReportServerName = 'ReportServer_SQL2016'
        $mockReportingServicesServiceName = 'SQLServerReportingServices'

        $mockInvokeRsCimMethod_ListReservedUrls = {
            return New-Object -TypeName Object |
                Add-Member -MemberType ScriptProperty -Name 'Application' -Value {
                return @(
                    $mockDynamicReportServerApplicationName,
                    $mockDynamicReportsApplicationName
                )
            } -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'UrlString' -Value {
                return @(
                    $mockDynamicReportServerApplicationUrlString,
                    $mockDynamicReportsApplicationUrlString
                )
            } -PassThru -Force
        }

        $mockGetCimInstance_ConfigurationSetting_NamedInstance = {
            return @(
                (
                    New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                        'MSReportServer_ConfigurationSetting'
                        'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v13/Admin'
                    ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'DatabaseName' -Value 'ReportServer' -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'DatabaseLogonType' -Value 2 -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstallationID' -Value 'local-installation-id' -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $mockDynamicIsInitialized -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockNamedInstanceName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value $mockVirtualDirectoryReportServerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value $mockVirtualDirectoryReportManagerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $mockDynamicSecureConnectionLevel -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $mockReportingServicesServiceName -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'WindowsServiceIdentityActual' -Value 'NT SERVICE\SQLServerReportingServices' -PassThru -Force
                ),
                (
                    # Array is a regression test for issue #819.
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $true -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value 'DummyInstance' -PassThru -Force
                )
            )
        }

        $mockGetCimInstance_ConfigurationSetting_DefaultInstance = {
            return New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                'MSReportServer_ConfigurationSetting'
                'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v13/Admin'
            ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName" -PassThru |
                Add-Member -MemberType NoteProperty -Name 'InstallationID' -Value 'local-installation-id' -PassThru |
                Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $false -PassThru |
                Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockDefaultInstanceName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value '' -PassThru |
                Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value '' -PassThru -Force |
                Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $mockDynamicSecureConnectionLevel -PassThru -Force |
                Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $mockReportingServicesServiceName -PassThru -Force |
                Add-Member -MemberType NoteProperty -Name 'WindowsServiceIdentityActual' -Value 'NT SERVICE\SQLServerReportingServices' -PassThru -Force
        }

        $mockGetCimInstance_ConfigurationSetting_ParameterFilter = {
            $ClassName -eq 'MSReportServer_ConfigurationSetting'
        }

        $mockGetCimInstance_Language = {
            return @{
                Language = '1033'
            }
        }

        $mockGetCimInstance_OperatingSystem_ParameterFilter = {
            $ClassName -eq 'Win32_OperatingSystem'
        }

        Mock -CommandName Get-SqlDscRSUrlReservation -MockWith $mockInvokeRsCimMethod_ListReservedUrls

        Mock -CommandName Import-SqlDscPreferredModule
        Mock -CommandName Invoke-SqlDscQuery
        Mock -CommandName Invoke-SqlDscQuery -MockWith {
            return @{
                Tables = @(
                    @{
                        Rows = @(
                            @{
                                DatabaseExists        = 0
                                CanViewAnyDatabase     = 1
                                IsReportServerDatabase = 0
                            }
                        )
                    }
                )
            }
        } -ParameterFilter {
            $PassThru -and $Query -match 'DB_ID'
        }
        Mock -CommandName Enable-SqlDscRsSecureConnection
        Mock -CommandName Disable-SqlDscRsSecureConnection
        Mock -CommandName Restart-SqlDscRSService
        Mock -CommandName Start-Sleep
        Mock -CommandName Set-SqlDscRSVirtualDirectory
        Mock -CommandName Add-SqlDscRSUrlReservation
        Mock -CommandName Remove-SqlDscRSUrlReservation
        Mock -CommandName Set-SqlDscRSUrlReservation
        Mock -CommandName Initialize-SqlDscRS
        Mock -CommandName Get-SqlDscRSDatabaseInstallation
        Mock -CommandName Request-SqlDscRSDatabaseScript -MockWith {
            return 'select * from something'
        }
        Mock -CommandName Request-SqlDscRSDatabaseRightsScript -MockWith {
            return 'select * from something'
        }
        Mock -CommandName Set-SqlDscRSDatabaseConnection

        $mockDynamicReportServerApplicationName = $mockReportServerApplicationName
        $mockDynamicReportsApplicationName = $mockReportsApplicationName
        $mockDynamicReportsApplicationUrlString = $mockReportsApplicationUrl
        $mockDynamicReportServerApplicationUrlString = $mockReportServerApplicationUrl

        InModuleScope -ScriptBlock {
            $script:mockNamedInstanceName = 'INSTANCE'
            $script:mockReportingServicesDatabaseServerName = 'SERVER'
            $script:mockReportingServicesDatabaseNamedInstanceName = $mockNamedInstanceName
        }
    }

    Context 'When the registry cannot supply the version for setup' -Tag 'RegistryOnly' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject] @{ InstanceName = 'SSRS' }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Registry unavailable'
            }
        }

        It 'Should stop before configuring the report server' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Set-TargetResource -InstanceName 'SSRS' -DatabaseServerName 'SERVER' -DatabaseInstanceName 'MSSQLSERVER' } |
                    Should-Throw -ExceptionMessage '*Registry unavailable*'
            }

            Should-NotInvoke -CommandName Set-SqlDscRSDatabaseConnection
        }
    }

    Context "When the system is not in the desired state (<TestCaseVersionName>)" -ForEach $sqlVersions {
        Context "When configuring a named instance that are not initialized (<TestCaseVersionName>)" {
            BeforeAll {
                $mockDynamicIsInitialized = $false

                Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                    return (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                }

                Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                    return 'ReportServerWebApp'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{
                        InstanceName   = $mockNamedInstanceName
                        CurrentVersion = "$TestCaseVersion.0.0.0"
                    }
                }

                Mock -CommandName Get-SqlDscRSVersion -MockWith {
                    return [System.Version] "$TestCaseVersion.0.0.0"
                }

                Mock -CommandName Test-TargetResource -MockWith {
                    return $true
                }
            }

            BeforeEach {
                Mock -CommandName Get-CimInstance `
                    -MockWith $mockGetCimInstance_Language `
                    -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
            }

            It 'Should configure Reporting Service without throwing an error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockDefaultParameters = @{
                        InstanceName         = $mockNamedInstanceName
                        DatabaseServerName   = $mockReportingServicesDatabaseServerName
                        DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        UseSsl               = $true
                    }

                    $null = Set-TargetResource @mockDefaultParameters
                }

                Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                    $RegistryOnly
                }

                Should-Invoke -CommandName Enable-SqlDscRsSecureConnection -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 1

                $expectedDatabaseName = if ($TestCaseVersion -ge 14)
                {
                    'ReportServer'
                }
                else
                {
                    "ReportServer`$$mockNamedInstanceName"
                }

                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -ParameterFilter {
                    $DatabaseName -eq $expectedDatabaseName
                } -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 3
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                    $StatementTimeout -eq 600
                } -Scope It -Times 3
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 2
            }

            It 'Should use the specified statement timeout for catalog checks and both database scripts' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockDefaultParameters = @{
                        InstanceName         = $mockNamedInstanceName
                        DatabaseServerName   = $mockReportingServicesDatabaseServerName
                        DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        StatementTimeout     = 30
                    }

                    $null = Set-TargetResource @mockDefaultParameters
                }

                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                    $StatementTimeout -eq 30
                } -Scope It -Times 3
            }

            It 'Should retain the required first-initialization restart when suppression is requested' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $parameters = @{ InstanceName = $mockNamedInstanceName; DatabaseServerName = $mockReportingServicesDatabaseServerName; DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName; SuppressRestart = $true }
                    $null = Set-TargetResource @parameters
                }
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 1 -Scope It
            }

            It 'Should accept either supported database visibility permission before creation' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $parameters = @{ InstanceName = $mockNamedInstanceName; DatabaseServerName = $mockReportingServicesDatabaseServerName; DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName }
                    $null = Set-TargetResource @parameters
                }
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                    $PassThru -and $Query -match "HAS_PERMS_BY_NAME\(NULL, NULL, 'VIEW ANY DATABASE'\) = 1 OR HAS_PERMS_BY_NAME\(NULL, NULL, 'ALTER ANY DATABASE'\) = 1"
                }
            }

            It 'Should check joining after creating a catalog initialized by another node' {
                Mock -CommandName Get-SqlDscRSDatabaseInstallation -MockWith {
                    @(
                        [PSCustomObject] @{ InstallationID = 'local-installation-id'; MachineName = 'LOCALSERVER'; InstanceName = 'INSTANCE'; IsInitialized = $false }
                        [PSCustomObject] @{ InstallationID = 'other-installation-id'; MachineName = 'OTHERSERVER'; InstanceName = 'INSTANCE'; IsInitialized = $true }
                    )
                }
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $parameters = @{ InstanceName = $mockNamedInstanceName; DatabaseServerName = $mockReportingServicesDatabaseServerName; DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName }
                    $null = { Set-TargetResource @parameters } | Should-Throw -ExceptionMessage '*DSC_SQLRS0003*'
                }
                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Get-SqlDscRSDatabaseInstallation -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 0 -Scope It
            }

            Context 'When catalog absence cannot be safely determined' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 0
                                            CanViewAnyDatabase     = 0
                                            IsReportServerDatabase = 0
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should fail closed before generating a database creation script' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $expectedError = '*ReportServer*SERVER\INSTANCE*VIEW ANY DATABASE*DSC_SQLRS0004*'

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage $expectedError
                    }

                    Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0
                }
            }

            Context 'When the derived database already exists' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 1
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = 1
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should connect to the existing derived database without generating a creation script' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $null = Set-TargetResource @mockDefaultParameters
                    }

                    $expectedDatabaseName = if ($TestCaseVersion -ge 14)
                    {
                        'ReportServer'
                    }
                    else
                    {
                        "ReportServer`$$mockNamedInstanceName"
                    }

                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $DatabaseName -eq $expectedDatabaseName
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                        $PassThru -and $Query -match "DB_ID\(N'$([System.Text.RegularExpressions.Regex]::Escape($expectedDatabaseName))'\)"
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Get-SqlDscRSDatabaseInstallation -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 1
                }

                Context 'When the local installation is waiting to join an initialized member' {
                    BeforeAll {
                        Mock -CommandName Get-SqlDscRSDatabaseInstallation -MockWith {
                            return @(
                                [PSCustomObject] @{
                                    InstallationID = 'local-installation-id'
                                    MachineName    = 'LOCALSERVER'
                                    InstanceName   = 'INSTANCE'
                                    IsInitialized  = $false
                                }
                                [PSCustomObject] @{
                                    InstallationID = 'initialized-installation-id'
                                    MachineName    = 'INITIALIZEDSERVER'
                                    InstanceName   = 'INSTANCE'
                                    IsInitialized  = $true
                                }
                            )
                        }
                    }

                    It 'Should throw an actionable error without attempting local initialization' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $mockDefaultParameters = @{
                                InstanceName         = $mockNamedInstanceName
                                DatabaseServerName   = $mockReportingServicesDatabaseServerName
                                DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            }

                            $expectedError = '*LOCALSERVER\INSTANCE*INITIALIZEDSERVER\INSTANCE*Scale-out Deployment*Add Server*DSC_SQLRS0003*'

                            $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage $expectedError
                        }

                        Should-Invoke -CommandName Get-SqlDscRSDatabaseInstallation -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When an existing database is not a complete report server catalog' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 1
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = 0
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should preserve the existing database and fail before configuration' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $expectedError = '*ReportServer*SERVER\INSTANCE*schema could not be verified*will not run*DSC_SQLRS0005*'

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage $expectedError
                    }

                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                        $PassThru -and $Query -match 'ConfigurationInfo.*IS NOT NULL AND OBJECT_ID\(.*Catalog.*IS NOT NULL'
                    }
                    Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0
                }
            }

            Context 'When an explicitly named database already exists' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 1
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = 1
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should connect to the existing database without generating a creation script' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            DatabaseName         = 'ReportServer_Custom'
                        }

                        $null = Set-TargetResource @mockDefaultParameters
                    }

                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -ParameterFilter {
                        $DatabaseName -eq 'ReportServer_Custom'
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $DatabaseName -eq 'ReportServer_Custom'
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                        $PassThru -and $Query -match "DB_ID\(N'ReportServer_Custom'\)"
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Get-SqlDscRSDatabaseInstallation -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 1
                }

                Context 'When the local installation is waiting to join an initialized member' {
                    BeforeAll {
                        Mock -CommandName Get-SqlDscRSDatabaseInstallation -MockWith {
                            return @(
                                [PSCustomObject] @{
                                    InstallationID = 'local-installation-id'
                                    MachineName    = 'LOCALSERVER'
                                    InstanceName   = 'INSTANCE'
                                    IsInitialized  = $false
                                }
                                [PSCustomObject] @{
                                    InstallationID = 'initialized-installation-id'
                                    MachineName    = 'INITIALIZEDSERVER'
                                    InstanceName   = 'INSTANCE'
                                    IsInitialized  = $true
                                }
                            )
                        }
                    }

                    It 'Should throw an actionable error without attempting local initialization' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $mockDefaultParameters = @{
                                InstanceName         = $mockNamedInstanceName
                                DatabaseServerName   = $mockReportingServicesDatabaseServerName
                                DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                                DatabaseName         = 'ReportServer_Custom'
                            }

                            $expectedError = '*LOCALSERVER\INSTANCE*INITIALIZEDSERVER\INSTANCE*Scale-out Deployment*Add Server*DSC_SQLRS0003*'

                            $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage $expectedError
                        }

                        Should-Invoke -CommandName Get-SqlDscRSDatabaseInstallation -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When an explicitly named database does not exist' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 0
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = 0
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should generate the database scripts using the explicit name' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            DatabaseName         = 'ReportServer_Custom'
                        }

                        $null = Set-TargetResource @mockDefaultParameters
                    }

                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -ParameterFilter {
                        $DatabaseName -eq 'ReportServer_Custom'
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -ParameterFilter {
                        $DatabaseName -eq 'ReportServer_Custom'
                    } -Scope It -Times 1
                }

                It 'Should escape apostrophes in the database existence query' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            DatabaseName         = "O'Brien"
                        }

                        $null = Set-TargetResource @mockDefaultParameters
                    }

                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                        $PassThru -and $Query -match "DB_ID\(N'O''Brien'\)"
                    } -Scope It -Times 1
                }
            }

            Context 'When another node creates the database concurrently' {
                BeforeEach {
                    $script:databaseExistenceQueryCallCount = 0

                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        $script:databaseExistenceQueryCallCount++

                        $databaseExists = [System.Int32] ($script:databaseExistenceQueryCallCount -gt 1)

                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = $databaseExists
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = $databaseExists
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }

                    Mock -CommandName Request-SqlDscRSDatabaseScript -MockWith {
                        return 'create report server database'
                    }

                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        throw 'Database already exists.'
                    } -ParameterFilter {
                        $Query -eq 'create report server database'
                    }
                }

                It 'Should recheck the catalog and continue when it is complete' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $null = Set-TargetResource @mockDefaultParameters
                    }

                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    } -Scope It -Times 2
                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                        $Query -eq 'create report server database'
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 1
                }

                Context 'When the concurrently created database is incomplete' {
                    BeforeEach {
                        Mock -CommandName Invoke-SqlDscQuery -MockWith {
                            $script:databaseExistenceQueryCallCount++

                            $databaseExists = [System.Int32] ($script:databaseExistenceQueryCallCount -gt 1)

                            return @{
                                Tables = @(
                                    @{
                                        Rows = @(
                                            @{
                                                DatabaseExists        = $databaseExists
                                                CanViewAnyDatabase     = 1
                                                IsReportServerDatabase = 0
                                            }
                                        )
                                    }
                                )
                            }
                        } -ParameterFilter {
                            $PassThru -and $Query -match 'DB_ID'
                        }
                    }

                    It 'Should preserve the original creation error' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $mockDefaultParameters = @{
                                InstanceName         = $mockNamedInstanceName
                                DatabaseServerName   = $mockReportingServicesDatabaseServerName
                                DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            }

                            $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage '*Database already exists*'
                        }

                        Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When there is no Reporting Services instance after Set-TargetResource has been called' {
                BeforeEach {
                    Mock -CommandName Get-ItemProperty
                    Mock -CommandName Test-TargetResource
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        # This tests should not pass the parameter Encrypt to test that det default value works.
                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            UseSsl               = $true
                            Encrypt              = 'Mandatory'
                        }

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage ('*' + $script:localizedData.TestFailedAfterSet)

                        Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                            $PesterBoundParameters.Keys -contains 'Encrypt'
                        } -Scope It -Times 3
                    }
                }
            }

            Context 'When it is not possible to evaluate OSLanguage' {
                BeforeEach {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return $null
                    } -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                            UseSsl               = $true
                        }

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw ('*' + 'Unable to find WMI object Win32_OperatingSystem.')
                    }
                }
            }

            Context 'When Configuration.ServiceName is null or empty for SQL Server version 14 and higher' {
                BeforeAll {
                    $mockDynamicIsInitialized = $false

                    $mockGetCimInstance_ConfigurationSetting_ServiceNameNull = {
                        return @(
                            (
                                New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                                    'MSReportServer_ConfigurationSetting'
                                    'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v14/Admin'
                                ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $false -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockNamedInstanceName -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value '' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value '' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $mockDynamicSecureConnectionLevel -PassThru -Force |
                                    Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $null -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                        return (& $mockGetCimInstance_ConfigurationSetting_ServiceNameNull)[0]
                    }

                    Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                        return 'ReportServerWebApp'
                    }

                    Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                        return @{
                            InstanceName   = $mockNamedInstanceName
                            CurrentVersion = '14.0.0.0'
                        }
                    }

                    Mock -CommandName Get-SqlDscRSVersion -MockWith {
                        return [System.Version] '14.0.0.0'
                    }

                    Mock -CommandName Get-CimInstance `
                        -MockWith $mockGetCimInstance_Language `
                        -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
                }

                It 'Should throw the correct error message when ServiceName is null' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage ('*' + ($script:localizedData.ServiceNameIsNullOrEmpty -f $mockNamedInstanceName))
                    }
                }

                It 'Should throw the correct error message when ServiceName is empty' {
                    Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                        return (
                            New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                                'MSReportServer_ConfigurationSetting'
                                'root/Microsoft/SQLServer/ReportServer/RS_SQL2016/v14/Admin'
                            ) | Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value '' -PassThru -Force
                        )
                    }

                    Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                        return 'ReportServerWebApp'
                    }

                    Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                        return @{
                            InstanceName   = $mockNamedInstanceName
                            CurrentVersion = '14.0.0.0'
                        }
                    }

                    Mock -CommandName Get-SqlDscRSVersion -MockWith {
                        return [System.Version] '14.0.0.0'
                    }

                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockDefaultParameters = @{
                            InstanceName         = $mockNamedInstanceName
                            DatabaseServerName   = $mockReportingServicesDatabaseServerName
                            DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                        }

                        $null = { Set-TargetResource @mockDefaultParameters } | Should-Throw -ExceptionMessage ('*' + ($script:localizedData.ServiceNameIsNullOrEmpty -f $mockNamedInstanceName))
                    }
                }
            }
        }

        Context "When configuring a named instance that are already initialized (<TestCaseVersionName>)" {
            BeforeAll {
                $mockDynamicIsInitialized = $true

                Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                    return (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                }

                Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                    return 'ReportServerWebApp'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{
                        InstanceName   = $mockNamedInstanceName
                        CurrentVersion = "$TestCaseVersion.0.0.0"
                    }
                }

                Mock -CommandName Get-SqlDscRSVersion -MockWith {
                    return [System.Version] "$TestCaseVersion.0.0.0"
                }

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        ReportServerReservedUrl = $mockReportServerApplicationUrl
                        ReportsReservedUrl      = $mockReportsApplicationUrl
                    }
                }

                Mock -CommandName Test-TargetResource -MockWith {
                    return $true
                }

                $testParameters = @{
                    DatabaseName                 = 'ReportServer'
                    InstanceName                 = $mockNamedInstanceName
                    DatabaseServerName           = $mockReportingServicesDatabaseServerName
                    DatabaseInstanceName         = $mockReportingServicesDatabaseNamedInstanceName
                    ReportServerVirtualDirectory = 'ReportServer_NewName'
                    ReportsVirtualDirectory      = 'Reports_NewName'
                    ReportServerReservedUrl      = 'https://+:4443'
                    ReportsReservedUrl           = 'https://+:4443'
                    UseSsl                       = $true
                }
            }

            BeforeEach {
                Mock -CommandName Get-CimInstance `
                    -MockWith $mockGetCimInstance_Language `
                    -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
            }

            It 'Should configure Reporting Service without throwing an error' {
                $null = Set-TargetResource @testParameters

                Should-Invoke -CommandName Enable-SqlDscRsSecureConnection -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 1
            }

            Context 'When the database connection also changes' {
                BeforeEach {
                    Mock -CommandName Invoke-SqlDscQuery -MockWith {
                        return @{
                            Tables = @(
                                @{
                                    Rows = @(
                                        @{
                                            DatabaseExists        = 1
                                            CanViewAnyDatabase     = 1
                                            IsReportServerDatabase = 1
                                        }
                                    )
                                }
                            )
                        }
                    } -ParameterFilter {
                        $PassThru -and $Query -match 'DB_ID'
                    }
                }

                It 'Should update the database connection and virtual directories' {
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseName = 'ReportServer_Custom'

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $DatabaseName -eq 'ReportServer_Custom'
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Scope It -Times 2
                    Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -Scope It -Times 2
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Scope It -Times 2
                    Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 2
                }

                It 'Should reconnect when only the SQL endpoint changes (<DatabaseServerName>/<DatabaseInstanceName>, explicit name: <ExplicitName>)' -ForEach @(
                    @{ DatabaseServerName = 'NEW_SERVER'; DatabaseInstanceName = 'INSTANCE'; ExplicitName = $true }
                    @{ DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'NEW_INSTANCE'; ExplicitName = $true }
                    @{ DatabaseServerName = 'NEW_SERVER'; DatabaseInstanceName = 'INSTANCE'; ExplicitName = $false }
                    @{ DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; ExplicitName = $false }
                ) {
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseServerName = $DatabaseServerName
                    $parameters.DatabaseInstanceName = $DatabaseInstanceName

                    if ($ExplicitName)
                    {
                        $parameters.DatabaseName = 'ReportServer'
                    }
                    else
                    {
                        $parameters.Remove('DatabaseName')
                    }
                    $expectedCatalog = 'ReportServer'

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $ServerName -eq $DatabaseServerName -and $DatabaseName -eq $expectedCatalog -and
                        (($DatabaseInstanceName -eq 'MSSQLSERVER' -and -not $InstanceName) -or $InstanceName -eq $DatabaseInstanceName)
                    } -Scope It -Times 1
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                }

                It 'Should retain the custom catalog when changing endpoints without DatabaseName' {
                    Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                        $configuration = (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                        $configuration.DatabaseName = 'ReportServer_ExistingCustom'
                        return $configuration
                    }
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseServerName = 'NEW_SERVER'
                    $parameters.Remove('DatabaseName')
                    $expectedCatalog = 'ReportServer_ExistingCustom'

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $ServerName -eq 'NEW_SERVER' -and $DatabaseName -eq $expectedCatalog
                    } -Scope It -Times 1
                }

                It 'Should treat an explicit default instance suffix as the same endpoint' {
                    Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                        $configuration = (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                        $configuration.DatabaseServerName = 'SERVER\MSSQLSERVER'
                        return $configuration
                    }
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseServerName = 'server'
                    $parameters.DatabaseInstanceName = 'mssqlserver'

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 0
                }

                Context 'When the selected catalog is absent on an initialized server' {
                    BeforeEach {
                        Mock -CommandName Invoke-SqlDscQuery -MockWith {
                            @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 0; CanViewAnyDatabase = 1; IsReportServerDatabase = 0 }) }) }
                        } -ParameterFilter { $PassThru -and $Query -match 'DB_ID' }
                    }

                    It 'Should stop before creation or attachment (<Change>)' -ForEach @(
                        @{ Change = 'catalog name'; NewServer = 'SERVER'; NewCatalog = 'ReportServer_Missing' }
                        @{ Change = 'SQL endpoint'; NewServer = 'NEW_SERVER'; NewCatalog = 'ReportServer' }
                        @{ Change = 'SQL endpoint with omitted name'; NewServer = 'NEW_SERVER'; NewCatalog = $null }
                    ) {
                        $parameters = $testParameters.Clone()
                        $parameters.DatabaseServerName = $NewServer
                        if ($NewCatalog)
                        {
                            $parameters.DatabaseName = $NewCatalog
                        }
                        else
                        {
                            $parameters.Remove('DatabaseName')
                        }

                        $null = { Set-TargetResource @parameters } | Should-Throw -ExceptionMessage '*DSC_SQLRS0006*'

                        Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0
                        Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0
                        Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter { -not $PassThru } -Scope It -Times 0
                        Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 0
                    }
                }

                It 'Should preserve omitted URL reservations during a <Change> change' -ForEach @(
                    @{ Change = 'catalog'; NewServer = 'SERVER'; NewCatalog = 'ReportServer_Custom' }
                    @{ Change = 'SQL endpoint'; NewServer = 'NEW_SERVER'; NewCatalog = 'ReportServer' }
                ) {
                    Mock -CommandName Get-TargetResource -MockWith {
                        @{
                            ReportServerReservedUrl = @('https://reports.example.test:443')
                            ReportsReservedUrl = @('https://portal.example.test:443')
                        }
                    }
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseServerName = $NewServer
                    $parameters.DatabaseName = $NewCatalog
                    $parameters.Remove('ReportServerReservedUrl')
                    $parameters.Remove('ReportsReservedUrl')

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Times 1 -Scope It
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 1 -Scope It -ParameterFilter {
                        $Application -eq $mockReportServerApplicationName -and $UrlString -eq 'https://reports.example.test:443'
                    }
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 1 -Scope It -ParameterFilter {
                        $Application -eq $mockReportsApplicationName -and $UrlString -eq 'https://portal.example.test:443'
                    }
                    Should-Invoke -CommandName Set-SqlDscRSUrlReservation -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0 -Scope It -ParameterFilter { $UrlString -eq 'http://+:80' }
                }

                It 'Should reject an initialized connection change with logon type <LogonType>' -ForEach @(
                    @{ LogonType = 0 }
                    @{ LogonType = 1 }
                    @{ LogonType = $null }
                ) {
                    Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                        $configuration = (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                        $configuration.DatabaseLogonType = $LogonType
                        return $configuration
                    }
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseServerName = 'NEW_SERVER'

                    $null = { Set-TargetResource @parameters } | Should-Throw -ExceptionMessage '*DSC_SQLRS0007*'
                    Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Times 0 -Scope It
                    Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -Times 0 -Scope It
                }

                It 'Should update the database connection when only the name casing changes' {
                    $parameters = $testParameters.Clone()
                    $parameters.DatabaseName = 'reportserver'

                    $null = Set-TargetResource @parameters

                    Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -ParameterFilter {
                        $DatabaseName -ceq 'reportserver'
                    } -Scope It -Times 1
                }
            }
        }

        Context "When configuring a named instance that are already initialized (<TestCaseVersionName>), suppress restart" {
            BeforeAll {
                $mockDynamicIsInitialized = $true

                Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                    return (& $mockGetCimInstance_ConfigurationSetting_NamedInstance)[0]
                }

                Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                    return 'ReportServerWebApp'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{
                        InstanceName   = $mockNamedInstanceName
                        CurrentVersion = "$TestCaseVersion.0.0.0"
                    }
                }

                Mock -CommandName Get-SqlDscRSVersion -MockWith {
                    return [System.Version] "$TestCaseVersion.0.0.0"
                }

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        ReportServerReservedUrl = $mockReportServerApplicationUrl
                        ReportsReservedUrl      = $mockReportsApplicationUrl
                    }
                }

                Mock -CommandName Test-TargetResource -MockWith {
                    return $true
                }

                $testParameters = @{
                    DatabaseName                 = 'ReportServer'
                    InstanceName                 = $mockNamedInstanceName
                    DatabaseServerName           = $mockReportingServicesDatabaseServerName
                    DatabaseInstanceName         = $mockReportingServicesDatabaseNamedInstanceName
                    ReportServerVirtualDirectory = 'ReportServer_NewName'
                    ReportsVirtualDirectory      = 'Reports_NewName'
                    ReportServerReservedUrl      = 'https://+:4443'
                    ReportsReservedUrl           = 'https://+:4443'
                    UseSsl                       = $true
                    SuppressRestart              = $true
                }
            }

            BeforeEach {
                Mock -CommandName Get-CimInstance `
                    -MockWith $mockGetCimInstance_Language `
                    -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
            }

            It 'Should configure Reporting Service without throwing an error' {
                $null = Set-TargetResource @testParameters

                Should-Invoke -CommandName Enable-SqlDscRsSecureConnection -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 0
            }

            It 'Should defer restart when changing an initialized SQL endpoint' {
                Mock -CommandName Invoke-SqlDscQuery -MockWith {
                    @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 1; CanViewAnyDatabase = 1; IsReportServerDatabase = 1 }) }) }
                } -ParameterFilter { $PassThru -and $Query -match 'DB_ID' }
                $parameters = $testParameters.Clone()
                $parameters.DatabaseServerName = 'NEW_SERVER'
                $parameters.RestartTimeout = 10

                $null = Set-TargetResource @parameters

                Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Times 1 -Scope It -ParameterFilter { $ServerName -eq 'NEW_SERVER' }
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 0 -Scope It
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 0 -Scope It
            }

        }

        Context "When configuring a default instance that are not initialized (<TestCaseVersionName>)" {
            BeforeAll {
                $mockDynamicIsInitialized = $false

                Mock -CommandName Test-TargetResource -MockWith {
                    return $true
                }

                $defaultParameters = @{
                    InstanceName         = $mockDefaultInstanceName
                    DatabaseServerName   = $mockReportingServicesDatabaseServerName
                    DatabaseInstanceName = $mockReportingServicesDatabaseDefaultInstanceName
                    # Testing passing Encrypt.
                    Encrypt                      = 'Optional'
                }
            }

            BeforeEach {
                # This mocks the SQL Server Reporting Services 2014 and older
                Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                    return (& $mockGetCimInstance_ConfigurationSetting_DefaultInstance)[0]
                }

                Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                    return 'ReportManager'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{
                        InstanceName   = $mockDefaultInstanceName
                        CurrentVersion = "$TestCaseVersion.0.0.0"
                    }
                }

                Mock -CommandName Get-SqlDscRSVersion -MockWith {
                    return [System.Version] "$TestCaseVersion.0.0.0"
                }

                Mock -CommandName Get-CimInstance `
                    -MockWith $mockGetCimInstance_Language `
                    -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
            }

            It 'Should configure Reporting Service without throwing an error' {
                $null = Set-TargetResource @defaultParameters

                Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationNameLegacy
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportServerApplicationName
                } -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                    $Application -eq $mockReportsApplicationNameLegacy
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 3
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 2

                Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -notcontains 'Encrypt'
                } -Scope It -Times 3
            }
        }
    }

    Context "When configuring a named instance of SQL Server Reporting Services 2019 that have been initialized by restarting the service" {
        BeforeAll {
            $script:alreadyCalledGetSqlDscRSConfiguration = $false
            $script:mockDynamicIsInitialized = $false
            $script:mockDynamicSecureConnectionLevel = $false

            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                if ($script:alreadyCalledGetSqlDscRSConfiguration)
                {
                    $script:mockDynamicIsInitialized = $true
                }
                else
                {
                    $script:alreadyCalledGetSqlDscRSConfiguration = $true
                }

                return (
                    New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList @(
                        'MSReportServer_ConfigurationSetting'
                        'root/Microsoft/SQLServer/ReportServer/RS_SQL2019/v15/Admin'
                    ) | Add-Member -MemberType NoteProperty -Name 'DatabaseServerName' -Value "$mockReportingServicesDatabaseServerName\$mockReportingServicesDatabaseNamedInstanceName" -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'IsInitialized' -Value $script:mockDynamicIsInitialized -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'InstanceName' -Value $mockNamedInstanceName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportServer' -Value $mockVirtualDirectoryReportServerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'VirtualDirectoryReportManager' -Value $mockVirtualDirectoryReportManagerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'SecureConnectionLevel' -Value $script:mockDynamicSecureConnectionLevel -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'ServiceName' -Value $mockReportingServicesServiceName -PassThru -Force |
                        Add-Member -MemberType NoteProperty -Name 'WindowsServiceIdentityActual' -Value 'NT SERVICE\SQLServerReportingServices' -PassThru
                )
            }

            Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith {
                return 'ReportServerWebApp'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName   = $mockNamedInstanceName
                    CurrentVersion = '15.0.0.0'
                }
            }

            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] '15.0.0.0'
            }

            Mock -CommandName Test-TargetResource -MockWith {
                return $true
            }

            $defaultParameters = @{
                InstanceName         = $mockNamedInstanceName
                DatabaseServerName   = $mockReportingServicesDatabaseServerName
                DatabaseInstanceName = $mockReportingServicesDatabaseNamedInstanceName
                UseSsl               = $false
            }
        }

        BeforeEach {
            Mock -CommandName Get-CimInstance `
                -MockWith $mockGetCimInstance_Language `
                -ParameterFilter $mockGetCimInstance_OperatingSystem_ParameterFilter
        }

        It 'Should configure Reporting Service without throwing an error' {
            $null = Set-TargetResource @defaultParameters

            Should-Invoke -CommandName Enable-SqlDscRsSecureConnection -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Disable-SqlDscRsSecureConnection -Exactly -Scope It -Times 0

            Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Scope It -Times 0

            Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Scope It -Times 1

            Should-Invoke -CommandName Request-SqlDscRSDatabaseRightsScript -Exactly -Scope It -Times 1

            Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Scope It -Times 1

            Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                $Application -eq $mockReportServerApplicationName
            } -Scope It -Times 1

            Should-Invoke -CommandName Set-SqlDscRSVirtualDirectory -Exactly -ParameterFilter {
                $Application -eq $mockReportsApplicationName
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq $mockReportServerApplicationName
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq $mockReportsApplicationName
            } -Scope It -Times 1

            Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 3
            Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlRS\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        Mock -CommandName Import-SqlDscPreferredModule
        Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
            return @{
                InstanceName   = 'INSTANCE'
                CurrentVersion = '15.0.0.0'
            }
        }
        Mock -CommandName Get-SqlDscRSVersion -MockWith { [System.Version] '15.0.0.0' }
        Mock -CommandName Invoke-SqlDscQuery -MockWith {
            @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 1; CanViewAnyDatabase = 1; IsReportServerDatabase = 1 }) }) }
        }
    }

    Context 'When <MockRegistryState>' -Tag 'RegistryOnly' -ForEach $incompleteInstallations {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith { $mockSetup }
            Mock -CommandName Get-SqlDscRSConfiguration
        }

        It 'Should return false before deriving the default catalog name' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Test-TargetResource -InstanceName 'SSRS' -DatabaseServerName 'SERVER' -DatabaseInstanceName 'MSSQLSERVER' |
                    Should-BeFalse
            }

            Should-NotInvoke -CommandName Get-SqlDscRSConfiguration
            Should-NotInvoke -CommandName Get-SqlDscRSVersion
            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }

        It 'Should return false without checking an explicit catalog' {
            InModuleScope -ScriptBlock {
                $testParameters = @{
                    InstanceName         = 'SSRS'
                    DatabaseServerName   = 'SERVER'
                    DatabaseInstanceName = 'MSSQLSERVER'
                    DatabaseName         = 'CustomCatalog'
                }

                Set-StrictMode -Version 1.0
                Test-TargetResource @testParameters | Should-BeFalse
            }

            Should-NotInvoke -CommandName Get-SqlDscRSConfiguration
            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }
    }

    Context 'When the registry cannot supply the version for the default catalog name' -Tag 'RegistryOnly' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    DatabaseServerName   = 'SERVER'
                    DatabaseInstanceName = 'MSSQLSERVER'
                    IsInitialized        = $false
                }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Registry unavailable'
            }
        }

        It 'Should stop before checking the catalog' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Test-TargetResource -InstanceName 'SSRS' -DatabaseServerName 'SERVER' -DatabaseInstanceName 'MSSQLSERVER' } |
                    Should-Throw -ExceptionMessage '*Registry unavailable*'
            }

            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When Reporting Services are not initialized' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $false
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        Encrypt              = 'Optional'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }

                Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                    $RegistryOnly
                }
            }
        }

        Context 'When current Report Server reserved URL is $null' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName      = 'MockDatabaseServer'
                        DatabaseInstanceName    = 'MockDatabaseInstance'
                        IsInitialized           = $false
                        ReportServerReservedUrl = $null
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName            = 'INSTANCE'
                        DatabaseServerName      = 'MockDatabaseServer'
                        DatabaseInstanceName    = 'MockDatabaseInstance'
                        ReportServerReservedUrl = 'ReportServer_SQL2016'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When current Reports reserved URL is $null' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $false
                        ReportsReservedUrl   = $null
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        ReportsReservedUrl   = 'Reports_SQL2016'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Report Server virtual directory is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName           = 'MockDatabaseServer'
                        DatabaseInstanceName         = 'MockDatabaseInstance'
                        IsInitialized                = $true
                        ReportServerVirtualDirectory = 'ReportServer_SQL2016'
                        ReportsVirtualDirectory      = 'Reports_SQL2016'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName                 = 'INSTANCE'
                        DatabaseServerName           = 'MockDatabaseServer'
                        DatabaseInstanceName         = 'MockDatabaseInstance'
                        ReportsVirtualDirectory      = 'Reports_SQL2016'
                        ReportServerVirtualDirectory = 'ReportServer_NewName'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters
                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Reports virtual directory is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName           = 'MockDatabaseServer'
                        DatabaseInstanceName         = 'MockDatabaseInstance'
                        IsInitialized                = $true
                        ReportServerVirtualDirectory = 'ReportServer_SQL2016'
                        ReportsVirtualDirectory      = 'Reports_SQL2016'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName                 = 'INSTANCE'
                        DatabaseServerName           = 'MockDatabaseServer'
                        DatabaseInstanceName         = 'MockDatabaseInstance'
                        ReportServerVirtualDirectory = 'ReportServer_SQL2016'
                        ReportsVirtualDirectory      = 'Reports_NewName'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Report Server Report Server reserved URLs is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName      = 'MockDatabaseServer'
                        DatabaseInstanceName    = 'MockDatabaseInstance'
                        IsInitialized           = $true
                        ReportServerReservedUrl = 'http://+:80'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName            = 'INSTANCE'
                        DatabaseServerName      = 'MockDatabaseServer'
                        DatabaseInstanceName    = 'MockDatabaseInstance'
                        ReportServerReservedUrl = 'https://+:443'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Report Server Reports reserved URLs is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $true
                        ReportsReservedUrl   = 'http://+:80'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        ReportsReservedUrl   = 'https://+:443'
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When SSL is not used' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseName = 'ReportServer'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $true
                        UseSsl               = $false
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        UseSsl               = $true
                    }

                    $resultTestTargetResource = Test-TargetResource @testParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When the configured database name is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $true
                        DatabaseName         = 'ReportServer'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        DatabaseName         = 'ReportServer_Custom'
                    }

                    Test-TargetResource @testParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -ParameterFilter {
                    $DatabaseName -eq 'ReportServer_Custom'
                } -Scope It -Times 1
            }
        }

        Context 'When only the configured database name casing is different' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $true
                        DatabaseName         = 'ReportServer_Custom'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        DatabaseName         = 'reportserver_custom'
                    }

                    Test-TargetResource @testParameters | Should-BeFalse
                }
            }
        }
    }

    Context 'When verifying catalog availability on a configured node' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                @{ IsInitialized = $true; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; DatabaseName = 'ReportServer' }
            }
            $availabilityParameters = @{ InstanceName = 'SSRS'; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER' }
        }

        It 'Should check SQL even when WMI matches' {
            Test-TargetResource @availabilityParameters | Should-BeTrue
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $PassThru -and $Query -match "DB_ID\(N'ReportServer'\)"
            }
        }

        It 'Should use the default statement timeout for catalog checks when omitted' {
            Test-TargetResource @availabilityParameters | Should-BeTrue
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $StatementTimeout -eq 600 -and $PassThru
            }
        }

        It 'Should use the configured statement timeout <Timeout> for catalog checks' -ForEach @(
            @{ Timeout = 30 }
            @{ Timeout = 0 }
        ) {
            Test-TargetResource @availabilityParameters -StatementTimeout $Timeout | Should-BeTrue
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $StatementTimeout -eq $Timeout -and $PassThru
            }
        }

        It 'Should preserve statement timeout <Timeout> in the fallback metadata query' -ForEach @(
            @{ Timeout = 30 }
            @{ Timeout = 0 }
        ) {
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                if ($Query -match 'AS CanInspectCatalog')
                {
                    @{ Tables = @(@{ Rows = @(@{ CanInspectCatalog = 1 }) }) }
                }
                else
                {
                    @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 1; CanViewAnyDatabase = 1; IsReportServerDatabase = 0 }) }) }
                }
            }
            $null = { Test-TargetResource @availabilityParameters -StatementTimeout $Timeout } | Should-Throw -ExceptionMessage '*DSC_SQLRS0005*'
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 2 -Scope It -ParameterFilter {
                $StatementTimeout -eq $Timeout -and $PassThru
            }
        }

        It 'Should accept either supported database visibility permission during Test' {
            Test-TargetResource @availabilityParameters | Should-BeTrue
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $PassThru -and $Query -match "HAS_PERMS_BY_NAME\(NULL, NULL, 'VIEW ANY DATABASE'\) = 1 OR HAS_PERMS_BY_NAME\(NULL, NULL, 'ALTER ANY DATABASE'\) = 1"
            }
        }

        It 'Should propagate a SQL connection failure without accepting WMI state' {
            Mock -CommandName Invoke-SqlDscQuery -MockWith { throw 'SQL unavailable' }
            $null = { Test-TargetResource @availabilityParameters } | Should-Throw -ExceptionMessage '*SQL unavailable*'
        }

        It 'Should reject absent markers with metadata visibility <CanInspect> and error <ErrorCode>' -ForEach @(
            @{ CanInspect = 1; ErrorCode = 'DSC_SQLRS0005' }
            @{ CanInspect = 0; ErrorCode = 'DSC_SQLRS0008' }
        ) {
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                if ($Query -match 'AS CanInspectCatalog')
                {
                    @{ Tables = @(@{ Rows = @(@{ CanInspectCatalog = $CanInspect }) }) }
                }
                else
                {
                    @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 1; CanViewAnyDatabase = 1; IsReportServerDatabase = 0 }) }) }
                }
            }
            $null = { Test-TargetResource @availabilityParameters } | Should-Throw -ExceptionMessage "*$ErrorCode*"
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $PassThru -and $Query -match 'ConfigurationInfo.*IS NOT NULL AND OBJECT_ID\(.*Catalog.*IS NOT NULL'
            }
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $DatabaseName -eq 'ReportServer' -and $Query -match 'AS CanInspectCatalog' -and $PassThru
            }
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 0 -Scope It -ParameterFilter { -not $PassThru }
        }

        It 'Should stop when the catalog disappears from an initialized node' {
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 0; CanViewAnyDatabase = 1 }) }) }
            }
            $null = { Test-TargetResource @availabilityParameters } | Should-Throw -ExceptionMessage '*DSC_SQLRS0006*'
        }

        It 'Should fail closed when missing-catalog visibility is uncertain' {
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 0; CanViewAnyDatabase = 0 }) }) }
            }
            $null = { Test-TargetResource @availabilityParameters } | Should-Throw -ExceptionMessage '*DSC_SQLRS0004*'
        }

        It 'Should allow an uninitialized node to request greenfield creation' {
            Mock -CommandName Get-TargetResource -MockWith { @{ IsInitialized = $false } }
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 0; CanViewAnyDatabase = 1 }) }) }
            }
            Test-TargetResource @availabilityParameters | Should-BeFalse
        }

        It 'Should retain and inspect a current custom catalog when DatabaseName is omitted' {
            Mock -CommandName Get-TargetResource -MockWith {
                @{ IsInitialized = $true; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; DatabaseName = 'Custom' }
            }
            Test-TargetResource @availabilityParameters | Should-BeTrue
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter { $Query.Contains("DB_ID(N'Custom')") }
        }

        It 'Should preserve the legacy named-instance default' {
            Mock -CommandName Get-SqlDscRSVersion -MockWith { [System.Version] '13.0.0.0' }
            Mock -CommandName Get-TargetResource -MockWith {
                @{ IsInitialized = $false; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; DatabaseName = 'ReportServer$INSTANCE' }
            }
            $parameters = $availabilityParameters.Clone()
            $parameters.InstanceName = 'INSTANCE'
            Test-TargetResource @parameters | Should-BeFalse
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter { $Query.Contains("DB_ID(N'ReportServer`$INSTANCE')") }
        }

        It 'Should format the localized catalog mismatch message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $parameters = @{ InstanceName = 'SSRS'; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; DatabaseName = 'Requested' }
                $result = Test-TargetResource @parameters -Verbose 4>&1
                $messages = @($result | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message })
                (($script:localizedData.DatabaseNameMismatch -f 'ReportServer', 'Requested') -in $messages) | Should-BeTrue
            }
        }

        It 'Should escape an explicit catalog and forward encryption' {
            Test-TargetResource @availabilityParameters -DatabaseName "O'Brien" -Encrypt Mandatory | Should-BeFalse
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $Query.Contains("DB_ID(N'O''Brien')") -and $Encrypt
            }
        }
    }

    Context 'When comparing the SQL endpoint' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                @{
                    IsInitialized = $true
                    DatabaseServerName = 'SERVER'
                    DatabaseInstanceName = 'INSTANCE'
                    DatabaseName = 'ReportServer'
                }
            }
        }

        It 'Should return <Expected> for <Server>/<SqlInstance> (explicit name: <ExplicitName>)' -ForEach @(
            @{ Server = 'NEW_SERVER'; SqlInstance = 'INSTANCE'; ExplicitName = $true; Expected = $false }
            @{ Server = 'SERVER'; SqlInstance = 'NEW_INSTANCE'; ExplicitName = $true; Expected = $false }
            @{ Server = 'NEW_SERVER'; SqlInstance = 'INSTANCE'; ExplicitName = $false; Expected = $false }
            @{ Server = 'SERVER'; SqlInstance = 'MSSQLSERVER'; ExplicitName = $false; Expected = $false }
            @{ Server = 'server'; SqlInstance = 'instance'; ExplicitName = $false; Expected = $true }
        ) {
            InModuleScope -Parameters @{ Server = $Server; SqlInstance = $SqlInstance; ExplicitName = $ExplicitName; Expected = $Expected } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $parameters = @{ InstanceName = 'SSRS'; DatabaseServerName = $Server; DatabaseInstanceName = $SqlInstance }
                if ($ExplicitName)
                {
                    $parameters.DatabaseName = 'ReportServer'
                }

                Test-TargetResource @parameters | Should-Be $Expected
            }
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    DatabaseName = 'ReportServer'
                    DatabaseServerName   = 'MockDatabaseServer'
                    DatabaseInstanceName = 'MockDatabaseInstance'
                    IsInitialized        = $true
                }
            }
        }

        It 'Should return state as in desired state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $defaultParameters = @{
                    InstanceName         = 'INSTANCE'
                    DatabaseServerName   = 'MockDatabaseServer'
                    DatabaseInstanceName = 'MockDatabaseInstance'
                }

                $resultTestTargetResource = Test-TargetResource @defaultParameters

                $resultTestTargetResource | Should-BeTrue
            }
        }

        Context 'When the database name matches' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        IsInitialized        = $true
                        DatabaseName         = 'ReportServer_Custom'
                    }
                }
            }

            It 'Should return state as in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $defaultParameters = @{
                        InstanceName         = 'INSTANCE'
                        DatabaseServerName   = 'MockDatabaseServer'
                        DatabaseInstanceName = 'MockDatabaseInstance'
                        DatabaseName         = 'ReportServer_Custom'
                    }

                    Test-TargetResource @defaultParameters | Should-BeTrue
                }
            }
        }
    }
}


Describe 'SqlRS catalog convergence' {
    BeforeAll {
        Mock -CommandName Get-SqlDscRSConfiguration -MockWith { $script:statefulRsConfiguration }
        Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
            return @{
                InstanceName   = 'SSRS'
                CurrentVersion = '15.0.0.0'
            }
        }
        Mock -CommandName Get-SqlDscRSVersion -MockWith { [System.Version] '15.0.0.0' }
        Mock -CommandName Get-SqlDscRSWebPortalApplicationName -MockWith { 'ReportServerWebApp' }
        Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
            @{ Application = @('ReportServerWebService', 'ReportServerWebApp'); UrlString = @('https://reports.example.test:443', 'https://portal.example.test:443') }
        }
        Mock -CommandName Get-CimInstance -MockWith { @{ OSLanguage = 1033 } }
        Mock -CommandName Import-SqlDscPreferredModule
        Mock -CommandName Invoke-SqlDscQuery -MockWith {
            if ($PassThru)
            {
                @{ Tables = @(@{ Rows = @(@{ DatabaseExists = 1; CanViewAnyDatabase = 1; IsReportServerDatabase = 1 }) }) }
            }
        }
        Mock -CommandName Request-SqlDscRSDatabaseRightsScript -MockWith { '-- rights script' }
        Mock -CommandName Request-SqlDscRSDatabaseScript
        Mock -CommandName Set-SqlDscRSDatabaseConnection -MockWith {
            $script:statefulRsConfiguration.DatabaseName = $DatabaseName
            $script:statefulRsConfiguration.DatabaseServerName = if ($InstanceName) { "$ServerName\$InstanceName" } else { $ServerName }
        }
        Mock -CommandName Restart-SqlDscRSService
        Mock -CommandName Set-SqlDscRSVirtualDirectory
        Mock -CommandName Set-SqlDscRSUrlReservation
    }

    BeforeEach {
        $script:statefulRsConfiguration = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSReportServer_ConfigurationSetting', 'root/Microsoft/SQLServer/ReportServer/RS_SSRS/v15/Admin'
        $properties = @{
            InstanceName = 'SSRS'
            DatabaseServerName = 'SERVER'
            DatabaseName = 'OldCatalog'
            DatabaseLogonType = 2
            IsInitialized = $true
            ServiceName = 'SQLServerReportingServices'
            WindowsServiceIdentityActual = 'NT SERVICE\SQLServerReportingServices'
            SecureConnectionLevel = 0
            VirtualDirectoryReportServer = 'ReportServer'
            VirtualDirectoryReportManager = 'Reports'
        }
        foreach ($key in $properties.Keys)
        {
            $script:statefulRsConfiguration | Add-Member -MemberType NoteProperty -Name $key -Value $properties[$key]
        }
    }

    It 'Should converge through real Get, Set and Test without a second connection change' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $parameters = @{ InstanceName = 'SSRS'; DatabaseServerName = 'SERVER'; DatabaseInstanceName = 'MSSQLSERVER'; DatabaseName = 'SelectedCatalog' }
            Test-TargetResource @parameters | Should-BeFalse
            $null = Set-TargetResource @parameters
            (Get-TargetResource @parameters).DatabaseName | Should-Be 'SelectedCatalog'
            Test-TargetResource @parameters | Should-BeTrue
            $null = Set-TargetResource @parameters
            Test-TargetResource @parameters | Should-BeTrue
        }
        Should-Invoke -CommandName Set-SqlDscRSDatabaseConnection -Exactly -Times 1 -Scope It
        Should-Invoke -CommandName Request-SqlDscRSDatabaseScript -Exactly -Times 0 -Scope It
    }
}
