[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSSetupConfiguration' {
    Context 'When Get-SqlDscInstalledInstance fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }

            Mock -CommandName Get-RegistryPropertyValue
        }

        It 'Should pass the original exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0

            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            function script:Get-CimInstance
            {
                param
                (
                    [System.String]
                    $ClassName,

                    [System.String]
                    $Namespace,

                    [System.String]
                    $Filter
                )

                $PSCmdlet.ThrowTerminatingError(
                    [System.Management.Automation.ErrorRecord]::new(
                        'StubNotImplemented',
                        'StubCalledError',
                        [System.Management.Automation.ErrorCategory]::InvalidOperation,
                        $MyInvocation.MyCommand
                    )
                )

            }
        }
    }

    AfterAll {
        InModuleScope -ScriptBlock {
            Remove-Item -Path 'function:script:Get-CimInstance' -Force
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscRSSetupConfiguration').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscRSSetupConfiguration'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[[-InstanceName] <string>] [[-Property] <string[]>] [-RegistryOnly] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Get-SqlDscRSSetupConfiguration'
            MockParameterName  = 'Property'
            MockExpectedValues = @(
                'InstanceName', 'InstallFolder', 'ServiceName', 'ErrorDumpDirectory',
                'CurrentVersion', 'CustomerFeedback', 'EnableErrorReporting', 'ProductVersion',
                'VirtualRootServer', 'ConfigFilePath', 'EditionID', 'EditionName',
                'IsSharePointIntegrated', 'InstanceId'
            )
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSSetupConfiguration').OutputType.Name)
        $mockExpectedOutputTypes = @('System.Management.Automation.PSObject[]')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When getting all Reporting Services instances' {
        # cSpell: ignore PBIRS rsreportserver
        BeforeAll {
            # Mock instance objects
            $mockSSRSInstance = @{
                InstanceName = 'SSRS'
                InstanceId   = 'SSRS'
                ServiceName  = 'ReportServer'
            }

            # Mock instance objects
            $mockPBIRSInstance = @{
                InstanceName = 'PBIRS'
                InstanceId   = 'PBIRS'
                ServiceName  = 'PowerBIReportServer'
            }

            # Mock registry values
            $mockInstallFolder = 'C:\Program Files\Microsoft SQL Server Reporting Services'
            $mockServiceName = 'SQLServerReportingServices'
            $mockVirtualRootServer = 'ReportServer'
            $mockConfigFilePath = 'C:\Program Files\Microsoft SQL Server Reporting Services\SSRS\ReportServer\rsreportserver.config'
            $mockErrorDumpDirectory = 'C:\Program Files\Microsoft SQL Server Reporting Services\SSRS\LogFiles'
            $mockCustomerFeedback = 0
            $mockEnableErrorReporting = 0
            $mockCurrentVersion = '15.0.1.0'
            $mockProductVersion = '15.0.1.0'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @($mockSSRSInstance, $mockPBIRSInstance)
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\Setup' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\Setup'
                ) -and
                $Name -eq 'InstallRootDirectory'
            } -MockWith {
                return $mockInstallFolder
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\Setup' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\Setup'
                ) -and
                $Name -eq 'ServiceName'
            } -MockWith {
                return $mockServiceName
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\Setup' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\Setup'
                ) -and
                $Name -eq 'RSVirtualRootServer'
            } -MockWith {
                return $mockVirtualRootServer
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\Setup' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\Setup'
                ) -and
                $Name -eq 'RsConfigFilePath'
            } -MockWith {
                return $mockConfigFilePath
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\CPE' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\CPE'
                ) -and
                $Name -eq 'ErrorDumpDir'
            } -MockWith {
                return $mockErrorDumpDirectory
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\CPE' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\CPE'
                ) -and
                $Name -eq 'CustomerFeedback'
            } -MockWith {
                return $mockCustomerFeedback
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\CPE' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\CPE'
                ) -and
                $Name -eq 'EnableErrorReporting'
            } -MockWith {
                return $mockEnableErrorReporting
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\MSSQLServer\CurrentVersion' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\MSSQLServer\CurrentVersion'
                ) -and
                $Name -eq 'CurrentVersion'
            } -MockWith {
                return $mockCurrentVersion
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                (
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\MSSQLServer\CurrentVersion' -or
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\PBIRS\MSSQLServer\CurrentVersion'
                ) -and
                $Name -eq 'ProductVersion'
            } -MockWith {
                return $mockProductVersion
            }

            Mock -CommandName Get-CimInstance -ParameterFilter {
                $Namespace -eq 'root\Microsoft\SqlServer\ReportServer\RS_SSRS\v15'
            } -MockWith {
                return [PSCustomObject] @{
                    EditionID              = 2176971986
                    EditionName            = 'SQL Server Developer'
                    IsSharePointIntegrated = $false
                    InstanceId             = 'SSRS'
                }
            }
            Mock -CommandName Get-CimInstance -ParameterFilter {
                $Namespace -eq 'root\Microsoft\SqlServer\ReportServer\RS_PBIRS\v15'
            } -MockWith {
                return [PSCustomObject] @{
                    EditionID              = 2176971986
                    EditionName            = 'SQL Server Developer'
                    IsSharePointIntegrated = $false
                    InstanceId             = 'PBIRS'
                }
            }
        }

        Context 'When requesting only registration properties' {
            It 'Should return the requested fields for each instance without reading setup settings' {
                $mockResult = Get-SqlDscRSSetupConfiguration -Property 'InstanceId', 'InstanceName'

                $mockResult.InstanceName | Should-BeCollection -Expected @('SSRS', 'PBIRS')
                Should-BeCollection -Actual $mockResult[0].PSObject.Properties.Name -Expected @('InstanceId', 'InstanceName')
                Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
                Should-NotInvoke -CommandName Get-RegistryPropertyValue
                Should-NotInvoke -CommandName Get-CimInstance
            }
        }

        Context 'When requesting registry properties from different keys' {
            It 'Should read each selected setting once per instance and skip CIM' {
                $mockResult = Get-SqlDscRSSetupConfiguration -Property 'ProductVersion', 'ErrorDumpDirectory', 'ServiceName', 'productversion'

                Should-BeCollection -Actual $mockResult[0].PSObject.Properties.Name -Expected @(
                    'ProductVersion', 'ErrorDumpDirectory', 'ServiceName'
                )
                $mockResult[0].ProductVersion | Should-Be $mockProductVersion
                $mockResult[0].ErrorDumpDirectory | Should-Be $mockErrorDumpDirectory
                $mockResult[1].ServiceName | Should-Be $mockServiceName
                Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 6 -Scope It
                Should-NotInvoke -CommandName Get-CimInstance
            }
        }

        It 'Should return all Reporting Services instances' {
            # Execute the command
            $result = Get-SqlDscRSSetupConfiguration

            $result | Should-BeCollection -Count 2

            $result[0].InstanceName | Should-Be $mockSSRSInstance.InstanceName
            $result[0].InstallFolder | Should-Be $mockInstallFolder
            $result[0].ServiceName | Should-Be $mockServiceName
            $result[0].VirtualRootServer | Should-Be $mockVirtualRootServer
            $result[0].ConfigFilePath | Should-Be $mockConfigFilePath
            $result[0].ErrorDumpDirectory | Should-Be $mockErrorDumpDirectory
            $result[0].CustomerFeedback | Should-Be $mockCustomerFeedback
            $result[0].EnableErrorReporting | Should-Be $mockEnableErrorReporting
            $result[0].CurrentVersion | Should-Be $mockCurrentVersion
            $result[0].ProductVersion | Should-Be $mockProductVersion
            $result[0].EditionID | Should-Be 2176971986
            $result[0].EditionName | Should-Be 'SQL Server Developer'
            $result[0].IsSharePointIntegrated | Should-BeFalse
            $result[0].InstanceId | Should-Be 'SSRS'

            $result[1].InstanceName | Should-Be $mockPBIRSInstance.InstanceName
            $result[1].InstallFolder | Should-Be $mockInstallFolder
            $result[1].ServiceName | Should-Be $mockServiceName
            $result[1].VirtualRootServer | Should-Be $mockVirtualRootServer
            $result[1].ConfigFilePath | Should-Be $mockConfigFilePath
            $result[1].ErrorDumpDirectory | Should-Be $mockErrorDumpDirectory
            $result[1].CustomerFeedback | Should-Be $mockCustomerFeedback
            $result[1].EnableErrorReporting | Should-Be $mockEnableErrorReporting
            $result[1].CurrentVersion | Should-Be $mockCurrentVersion
            $result[1].ProductVersion | Should-Be $mockProductVersion
            $result[1].EditionID | Should-Be 2176971986
            $result[1].EditionName | Should-Be 'SQL Server Developer'
            $result[1].IsSharePointIntegrated | Should-BeFalse
            $result[1].InstanceId | Should-Be 'PBIRS'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -ParameterFilter {
                $ServiceType -eq 'ReportingServices' -and
                -not $PSBoundParameters.ContainsKey('InstanceName')
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 18 -Scope It
        }
    }

    Context 'When getting a specific Reporting Services instance' {
        BeforeAll {
            # Mock instance objects
            $mockSSRSInstance = @{
                InstanceName   = 'SSRS'
                InstanceId     = 'SSRS'
                ServiceName    = 'ReportServer'
                CurrentVersion = '15.0.1.0'
            }

            # Mock registry values
            #$mockInstallFolder = 'C:\Program Files\Microsoft SQL Server Reporting Services'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @($mockSSRSInstance)
            }

            Mock -CommandName Get-RegistryPropertyValue
            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\MSSQLServer\CurrentVersion' -and
                $Name -eq 'CurrentVersion'
            } -MockWith {
                return '15.0.1.0'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return [PSCustomObject] @{
                    EditionID              = 2176971986
                    EditionName            = 'SQL Server Developer'
                    IsSharePointIntegrated = $false
                    Version                = '15.0.1.0'
                    InstanceId             = 'SSRS'
                }
            }
        }

        Context 'When requesting only the edition ID' {
            It 'Should read the version for the CIM namespace and return only EditionID' {
                $mockResult = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'EditionID'

                $mockResult.PSObject.Properties.Name | Should-Be 'EditionID'
                $mockResult.EditionID | Should-Be 2176971986
                Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Namespace -eq 'root\Microsoft\SqlServer\ReportServer\RS_SSRS\v15' -and
                    $ClassName -eq 'MSReportServer_Instance' -and $Filter -eq "InstanceId='SSRS'"
                }
            }
        }

        Context 'When requesting the current version and multiple CIM properties' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSVersion -MockWith {
                    return [System.Version] '15.0.1.0'
                }
            }

            It 'Should reuse the version and query CIM once' {
                $mockProperties = @('EditionName', 'CurrentVersion', 'IsSharePointIntegrated')
                $mockResult = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property $mockProperties

                Should-BeCollection -Actual $mockResult.PSObject.Properties.Name -Expected $mockProperties
                $mockResult.EditionName | Should-Be 'SQL Server Developer'
                $mockResult.CurrentVersion | Should-Be '15.0.1.0'
                $mockResult.IsSharePointIntegrated | Should-BeFalse
                Should-Invoke -CommandName Get-SqlDscRSVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceId -eq 'SSRS' -and $AllowMissing
                }
                Should-NotInvoke -CommandName Get-RegistryPropertyValue
                Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1 -Scope It
            }
        }

        Context 'When requesting a CIM property with RegistryOnly' {
            It 'Should return the selected property as null without reading the version or querying CIM' {
                $mockResult = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'EditionName' -RegistryOnly

                $mockResult.PSObject.Properties.Name | Should-Be 'EditionName'
                $mockResult.EditionName | Should-BeNull
                Should-NotInvoke -CommandName Get-RegistryPropertyValue
                Should-NotInvoke -CommandName Get-CimInstance
            }
        }

        It 'Should return the correct instance' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS'

            $result.InstanceName | Should-Be 'SSRS'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -ParameterFilter {
                $ServiceType -eq 'ReportingServices' -and
                $InstanceName -eq 'SSRS'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 10 -Scope It
        }
    }

    Context 'When the registry identifies an installation and the CIM provider fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'SSRS'
                }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                switch ($Name)
                {
                    'InstallRootDirectory' { return 'C:\Reports' }
                    'CurrentVersion' { return '16.0.1.0' }
                }
            }

            Mock -CommandName Get-CimInstance -MockWith {
                throw 'Report server provider unavailable'
            }
        }

        It 'Should return the registry values without querying CIM with RegistryOnly' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -RegistryOnly -ErrorAction 'Stop'

            $result.InstanceName | Should-Be 'SSRS'
            $result.InstanceId | Should-Be 'SSRS'
            $result.InstallFolder | Should-Be 'C:\Reports'
            $result.CurrentVersion | Should-Be '16.0.1.0'
            $result.EditionID | Should-BeNull
            $result.EditionName | Should-BeNull
            $result.IsSharePointIntegrated | Should-BeNull

            Should-NotInvoke -CommandName Get-CimInstance
        }

        It 'Should report the CIM failure for a full configuration' {
            $null = { Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Report server provider unavailable*'
        }
    }

    Context 'When no instances are found' {
        Context 'When the Instance Names key is absent' {
            BeforeAll {
                Mock -CommandName Get-ChildItem -MockWith {
                    throw [System.Management.Automation.ItemNotFoundException]::new()
                }

                Mock -CommandName Get-RegistryPropertyValue
            }

            It 'Should return no configuration without reporting a failure' {
                $result = Get-SqlDscRSSetupConfiguration -ErrorAction 'Stop'

                $result | Should-BeNull
                Should-NotInvoke -CommandName Get-RegistryPropertyValue
            }
        }

        Context 'When a specific instance name is specified but not found' {
            BeforeAll {
                Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                    return @()
                }
            }

            It 'Should return an empty array' {
                # Execute the command
                $result = Get-SqlDscRSSetupConfiguration -InstanceName 'NonExistentInstance'

                $result | Should-BeFalsy
            }
        }
    }

    Context 'When optional registry values are absent' {
        BeforeAll {
            # Mock instance objects
            $mockSSRSInstance = @{
                InstanceName = 'SSRS'
                InstanceId   = 'SSRS'
                ServiceName  = 'ReportServer'
            }

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @($mockSSRSInstance)
            }

            Mock -CommandName Get-RegistryPropertyValue
        }

        It 'Should return null for registry values' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
            $result.InstallFolder | Should-BeNull
            $result.ServiceName | Should-BeNull
            $result.VirtualRootServer | Should-BeNull
            $result.ConfigFilePath | Should-BeNull
            $result.ErrorDumpDirectory | Should-BeNull
            $result.CustomerFeedback | Should-BeNull
            $result.EnableErrorReporting | Should-BeNull
            $result.CurrentVersion | Should-BeNull
            $result.ProductVersion | Should-BeNull
            $result.InstanceId | Should-Be 'SSRS'

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 10 -Scope It -ParameterFilter {
                $AllowMissing -and $ErrorAction -eq 'Stop'
            }
        }
    }

    Context 'When registry access fails during discovery' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'SSRS'
                }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }

            Mock -CommandName Get-CimInstance
        }

        It 'Should report the registry failure with RegistryOnly' {
            $null = { Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -RegistryOnly -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Access denied*'
        }

        It 'Should report the failure and skip the fallback and CIM lookup' {
            $null = { Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage 'Access denied'

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-CimInstance
        }
    }

    Context 'When an instance registry read fails before another instance' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @(
                    @{ InstanceName = 'SSRS'; InstanceId = 'SSRS' }
                    @{ InstanceName = 'PBIRS'; InstanceId = 'PBIRS' }
                )
            }

            Mock -CommandName Get-RegistryPropertyValue

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $Path -like '*\SSRS\*'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'C:\PBIRS'
            } -ParameterFilter {
                $Path -like '*\PBIRS\*' -and $Name -eq 'InstallRootDirectory'
            }

            Mock -CommandName Get-CimInstance
        }

        It 'Should report the first read error and return the next configuration' {
            $mockResult = @(Get-SqlDscRSSetupConfiguration -RegistryOnly -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Access denied'
            $mockResult[1].InstanceName | Should-Be 'PBIRS'
            $mockResult[1].InstallFolder | Should-Be 'C:\PBIRS'

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Path -like '*\SSRS\*'
            }
            Should-NotInvoke -CommandName Get-CimInstance
        }

        It 'Should stop before the next instance with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscRSSetupConfiguration -RegistryOnly -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0

            Should-NotInvoke -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -like '*\PBIRS\*'
            }
            Should-NotInvoke -CommandName Get-CimInstance
        }
    }

    Context 'When getting SSRS 2016 instance where InstanceName differs from InstanceId' {
        BeforeAll {
            # Mock SSRS 2016 instance where InstanceName = "MSSQLSERVER" but InstanceId = "MSRS13.MSSQLSERVER"
            $mockSSRS2016Instance = @{
                InstanceName = 'MSSQLSERVER'
                InstanceId   = 'MSRS13.MSSQLSERVER'
                ServiceName  = 'ReportServer'
            }

            # Mock registry values
            $mockSQLPath = 'C:\Program Files\Microsoft SQL Server\MSRS13.MSSQLSERVER\Reporting Services\'
            $mockServiceName = $null
            $mockVirtualRootServer = 'ReportServer'
            $mockConfigFilePath = $null
            $mockErrorDumpDirectory = $null
            $mockProductVersion = $null
            $mockCustomerFeedback = 1
            $mockEnableErrorReporting = 1
            $mockCurrentVersion = '13.0.6404.1'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @($mockSSRS2016Instance)
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'InstallRootDirectory'
            } -MockWith {
                return $null
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'SQLPath'
            } -MockWith {
                return $mockSQLPath
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'ServiceName'
            } -MockWith {
                return $mockServiceName
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'RSVirtualRootServer'
            } -MockWith {
                return $mockVirtualRootServer
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'RsConfigFilePath'
            } -MockWith {
                return $mockConfigFilePath
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'ErrorDumpDir'
            } -MockWith {
                return $mockErrorDumpDirectory
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'CustomerFeedback'
            } -MockWith {
                return $mockCustomerFeedback
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'EnableErrorReporting'
            } -MockWith {
                return $mockEnableErrorReporting
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\MSSQLServer\CurrentVersion' -and
                $Name -eq 'CurrentVersion'
            } -MockWith {
                return $mockCurrentVersion
            }

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\MSSQLServer\CurrentVersion' -and
                $Name -eq 'ProductVersion'
            } -MockWith {
                return $mockProductVersion
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return [PSCustomObject] @{
                    EditionID              = 610778273
                    EditionName            = 'SQL Server Developer'
                    IsSharePointIntegrated = $false
                    InstanceId             = 'MSRS13.MSSQLSERVER'
                }
            }
        }

        It 'Should use InstanceId in registry paths and return correct configuration' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'MSSQLSERVER'
            $result.InstanceId | Should-Be 'MSRS13.MSSQLSERVER'
            $result.InstallFolder | Should-Be $mockSQLPath.TrimEnd('\')
            $result.ServiceName | Should-Be $mockServiceName
            $result.VirtualRootServer | Should-Be $mockVirtualRootServer
            $result.ConfigFilePath | Should-Be $mockConfigFilePath
            $result.ErrorDumpDirectory | Should-Be $mockErrorDumpDirectory
            $result.CustomerFeedback | Should-Be $mockCustomerFeedback
            $result.EnableErrorReporting | Should-Be $mockEnableErrorReporting
            $result.CurrentVersion | Should-Be $mockCurrentVersion
            $result.ProductVersion | Should-Be $mockProductVersion
            $result.EditionID | Should-Be 610778273
            $result.EditionName | Should-Be 'SQL Server Developer'
            $result.IsSharePointIntegrated | Should-BeFalse

            # Verify that registry paths used InstanceId, not InstanceName
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'InstallRootDirectory'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'SQLPath'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'ServiceName'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'RSVirtualRootServer'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'RsConfigFilePath'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'ErrorDumpDir'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'CustomerFeedback'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\CPE' -and
                $Name -eq 'EnableErrorReporting'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\MSSQLServer\CurrentVersion' -and
                $Name -eq 'CurrentVersion'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\MSSQLServer\CurrentVersion' -and
                $Name -eq 'ProductVersion'
            } -Times 1 -Scope It

            Should-NotInvoke -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -like 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSSQLSERVER*'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1 -Scope It
        }
    }

    Context 'When getting SSRS 2016 instance installed to the drive root' {
        BeforeAll {
            $mockSSRS2016Instance = @{
                InstanceName = 'MSSQLSERVER'
                InstanceId   = 'MSRS13.MSSQLSERVER'
                ServiceName  = 'ReportServer'
            }

            # Mock registry values
            $mockSQLPath = 'C:\'
            $mockServiceName = $null
            $mockVirtualRootServer = 'ReportServer'
            $mockConfigFilePath = $null
            $mockErrorDumpDirectory = $null
            $mockProductVersion = $null
            $mockCustomerFeedback = 1
            $mockEnableErrorReporting = 1
            $mockCurrentVersion = '13.0.6404.1'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @($mockSSRS2016Instance)
            }

            Mock -CommandName Get-RegistryPropertyValue

            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\Setup' -and
                $Name -eq 'SQLPath'
            } -MockWith {
                return $mockSQLPath
            }
        }

        It 'Should return correct install folder' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'MSSQLSERVER'

            $result.InstallFolder | Should-Be $mockSQLPath

        }
    }
}
