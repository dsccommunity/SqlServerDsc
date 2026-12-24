[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSVersion' {
    Context 'When validating parameter sets' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'Get-SqlDscRSVersion').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSVersion'
                MockParameterSetName   = 'BySetupConfiguration'
                MockExpectedParameters = '[-SetupConfiguration] <Object> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSVersion'
                MockParameterSetName   = 'ByInstanceName'
                MockExpectedParameters = '-InstanceName <string> [-AllowMissing] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSVersion'
                MockParameterSetName   = 'ByInstanceId'
                MockExpectedParameters = '-InstanceId <string> [-AllowMissing] [<CommonParameters>]'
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

        It 'Should use BySetupConfiguration as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscRSVersion').DefaultParameterSet | Should-Be 'BySetupConfiguration'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSVersion'
                MockParameterSetName           = 'BySetupConfiguration'
                MockExpectedPipelineParameters = @('SetupConfiguration')
            }
            @{
                MockCommandName                = 'Get-SqlDscRSVersion'
                MockParameterSetName           = 'ByInstanceName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscRSVersion'
                MockParameterSetName           = 'ByInstanceId'
                MockExpectedPipelineParameters = @()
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSVersion').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Version') -IgnoreOrder
        }
    }

    Context 'When reading an installed version' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = 'MSRS13.MSSQLSERVER' }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return '13.0.6404.1'
            }
        }

        It 'Should use the registered instance ID for the version lookup' {
            $mockVersion = Get-SqlDscRSVersion -InstanceName 'MSSQLSERVER'

            $mockVersion | Should-Be ([System.Version] '13.0.6404.1')
            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'MSSQLSERVER' -and $ServiceType -eq 'ReportingServices'
            }
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.MSSQLSERVER\MSSQLServer\CurrentVersion' -and
                $Name -eq 'CurrentVersion'
            }
        }

        It 'Should skip discovery for a supplied instance ID' {
            $mockVersion = Get-SqlDscRSVersion -InstanceId 'PBIRS'

            $mockVersion | Should-Be ([System.Version] '13.0.6404.1')
            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Path -like '*\PBIRS\MSSQLServer\CurrentVersion' -and $Name -eq 'CurrentVersion'
            }
        }

        It 'Should use a supplied setup configuration without any lookup' {
            $mockSetupConfiguration = [PSCustomObject] @{ CurrentVersion = '16.0.1.0' }

            $mockVersion = $mockSetupConfiguration | Get-SqlDscRSVersion

            $mockVersion | Should-Be ([System.Version] '16.0.1.0')
            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }

    Context 'When the instance is not registered' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
            Mock -CommandName Get-RegistryPropertyValue
        }

        It 'Should return no version and skip the registry value' {
            Get-SqlDscRSVersion -InstanceName 'SSRS' -ErrorAction 'Stop' | Should-BeNull

            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }

    Context 'When the version value is missing' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue
        }

        It 'Should return no version with AllowMissing' {
            Get-SqlDscRSVersion -InstanceId 'SSRS' -AllowMissing -ErrorAction 'Stop' | Should-BeNull
        }

        It 'Should report a missing version by default' {
            $null = { Get-SqlDscRSVersion -InstanceId 'SSRS' -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'GSRSV0001,Get-SqlDscRSVersion'
        }
    }

    Context 'When version access fails' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should preserve the read failure even with AllowMissing' {
            $null = { Get-SqlDscRSVersion -InstanceId 'SSRS' -AllowMissing } |
                Should-Throw -AllowNonTerminatingError -ExceptionType ([System.UnauthorizedAccessException])
        }
    }

    Context 'When the registry contains an invalid version' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith { return 'unknown' }
        }

        It 'Should report the invalid version even with AllowMissing' {
            $null = { Get-SqlDscRSVersion -InstanceId 'SSRS' -AllowMissing -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'GSRSV0001,Get-SqlDscRSVersion'
        }
    }

    Context 'When getting the version successfully' {
        It 'Should return the version for SQL Server 2016 (version 13)' {
            $mockSetupConfiguration = @{
                CurrentVersion = '13.0.4001.0'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSVersion

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 13
            $result.Minor | Should-Be 0
            $result.Build | Should-Be 4001
            $result.Revision | Should-Be 0
        }

        It 'Should return the version for SQL Server 2017 (version 14)' {
            $mockSetupConfiguration = @{
                CurrentVersion = '14.0.600.250'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSVersion

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 14
            $result.Minor | Should-Be 0
            $result.Build | Should-Be 600
            $result.Revision | Should-Be 250
        }

        It 'Should return the version for SQL Server 2019 (version 15)' {
            $mockSetupConfiguration = @{
                CurrentVersion = '15.0.1100.0'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSVersion

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 15
        }

        It 'Should return the version for SQL Server 2022 (version 16)' {
            $mockSetupConfiguration = @{
                CurrentVersion = '16.0.1000.6'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSVersion

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 16
        }

        It 'Should return the version for SQL Server 2014 (version 12)' {
            $mockSetupConfiguration = @{
                CurrentVersion = '12.0.4100.0'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSVersion

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 12
        }
    }

    Context 'When CurrentVersion is null or empty' {
        It 'Should report a null CurrentVersion' {
            $mockSetupConfiguration = @{
                CurrentVersion = $null
            }

            $mockResult = @($mockSetupConfiguration | Get-SqlDscRSVersion -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSRSV0001,Get-SqlDscRSVersion'
        }

        It 'Should report an empty CurrentVersion' {
            $mockSetupConfiguration = @{
                CurrentVersion = ''
            }

            $mockResult = @($mockSetupConfiguration | Get-SqlDscRSVersion -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSRSV0001,Get-SqlDscRSVersion'
        }
    }

    Context 'When using parameter instead of pipeline input' {
        It 'Should return the version from the SetupConfiguration parameter' {
            $mockSetupConfiguration = @{
                CurrentVersion = '15.0.1100.0'
            }

            $result = Get-SqlDscRSVersion -SetupConfiguration $mockSetupConfiguration

            $result | Should-HaveType ([System.Version])
            $result.Major | Should-Be 15
        }
    }
}
