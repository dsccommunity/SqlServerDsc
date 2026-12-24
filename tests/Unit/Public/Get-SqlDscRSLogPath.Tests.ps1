[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSLogPath' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.SSRS\CPE'

        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            return @{
                InstanceName = $InstanceName
                InstanceId   = 'MSRS13.SSRS'
            }
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw [System.UnauthorizedAccessException]::new('Unexpected registry read')
        }
    }

    Context 'When a lookup by setup instance name fails before another instance' {
        BeforeAll {
            $mockSetupConfigurations = @(
                [PSCustomObject] @{ InstanceName = 'First' }
                [PSCustomObject] @{ InstanceName = 'SSRS' }
                [PSCustomObject] @{ InstanceName = 'PBIRS' }
            )

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = $InstanceName }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\SSRS\CPE'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'C:\First\LogFiles'
            } -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\First\CPE'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'C:\PBIRS\LogFiles'
            } -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\PBIRS\CPE'
            }
        }

        It 'Should return the first and third log paths with ErrorAction Continue' {
            $mockResult = @($mockSetupConfigurations | Get-SqlDscRSLogPath -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-Be 'C:\First\LogFiles'
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Access denied'
            $mockResult[2] | Should-Be 'C:\PBIRS\LogFiles'
            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 3 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 3 -Scope It -ParameterFilter {
                $Name -eq 'ErrorDumpDir'
            }
        }

        It 'Should skip the third instance with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockSetupConfigurations | Get-SqlDscRSLogPath -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Access denied'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-Be 'C:\First\LogFiles'
            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 2 -Scope It -ParameterFilter {
                $Name -eq 'ErrorDumpDir'
            }
            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance -ParameterFilter { $InstanceName -eq 'PBIRS' }
        }
    }

    Context 'When parameter validation' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'Get-SqlDscRSLogPath').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSLogPath'
                MockParameterSetName   = 'ByInstanceName'
                MockExpectedParameters = '-InstanceName <string> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSLogPath'
                MockParameterSetName   = 'ByConfiguration'
                MockExpectedParameters = '-Configuration <ciminstance> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSLogPath'
                MockParameterSetName   = 'BySetupConfiguration'
                MockExpectedParameters = '-SetupConfiguration <Object> [<CommonParameters>]'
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

        It 'Should use ByConfiguration as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscRSLogPath').DefaultParameterSet | Should-Be 'ByConfiguration'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSLogPath'
                MockParameterSetName           = 'ByInstanceName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscRSLogPath'
                MockParameterSetName           = 'ByConfiguration'
                MockExpectedPipelineParameters = @('Configuration')
            }
            @{
                MockCommandName                = 'Get-SqlDscRSLogPath'
                MockParameterSetName           = 'BySetupConfiguration'
                MockExpectedPipelineParameters = @('SetupConfiguration')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSLogPath').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When the Reporting Services instance is found' {
        BeforeAll {
            $mockLogPath = 'C:\Program Files\SSRS\SSRS\LogFiles'

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockLogPath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'ErrorDumpDir' -and $AllowMissing
            }
        }

        It 'Should return the log file path' {
            $result = Get-SqlDscRSLogPath -InstanceName 'SSRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Reporting Services instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'NonExistent' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0001*'

            Should-NotInvoke -CommandName Get-RegistryPropertyValue

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When the ErrorDumpDirectory is empty' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Name -eq 'ErrorDumpDir'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'SSRS' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0002*'

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting log path for Power BI Report Server' {
        # cSpell: ignore PBIRS
        BeforeAll {
            $mockLogPath = 'C:\Program Files\PBIRS\PBIRS\LogFiles'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = 'PBIRS' }
            } -ParameterFilter {
                $InstanceName -eq 'PBIRS' -and $ServiceType -eq 'ReportingServices'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockLogPath
            } -ParameterFilter {
                $Path -like '*\PBIRS\CPE' -and $Name -eq 'ErrorDumpDir' -and $AllowMissing
            }
        }

        It 'Should return the log file path for PBIRS' {
            $result = Get-SqlDscRSLogPath -InstanceName 'PBIRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When passing setup properties via the pipeline' {
        BeforeAll {
            $mockLogPath = 'C:\Program Files\SSRS\SSRS\LogFiles'

            $mockSetupConfiguration = [PSCustomObject]@{
                InstanceName       = 'SSRS'
                InstallFolder      = 'C:\Program Files\SSRS'
                ErrorDumpDirectory = $mockLogPath
                ServiceName        = 'SQLServerReportingServices'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should use the supplied log path from the pipeline' {
            $mockResult = $mockSetupConfiguration | Get-SqlDscRSLogPath

            $mockResult | Should-Be $mockLogPath
            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should use a selected log path without an instance name' {
            $mockResult = Get-SqlDscRSLogPath -SetupConfiguration ([PSCustomObject] @{ ErrorDumpDirectory = $mockLogPath })

            $mockResult | Should-Be $mockLogPath
            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }
    }
}
