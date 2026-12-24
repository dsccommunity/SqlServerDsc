[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSDatabaseInstallation' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSDatabaseInstallation').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSDatabaseInstallation'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSDatabaseInstallation'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSDatabaseInstallation').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Management.Automation.PSCustomObject')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When getting report server installations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            # The CIM method returns GUIDs without braces
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Length          = 2
                    InstallationIDs = @('c59fadae-f8ee-46ee-b063-f8d89872100c', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890')
                    MachineNames    = @('SERVER1', 'SERVER2')
                    InstanceNames   = @('SSRS', 'SSRS')
                    IsInitialized   = @($true, $true)
                }
            }
        }

        It 'Should return installation objects with GUIDs without braces' {
            $result = $mockCimInstance | Get-SqlDscRSDatabaseInstallation

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 2
            $result[0].InstallationID | Should-Be 'c59fadae-f8ee-46ee-b063-f8d89872100c'
            $result[0].MachineName | Should-Be 'SERVER1'
            $result[0].InstanceName | Should-Be 'SSRS'
            $result[0].IsInitialized | Should-BeTrue
            $result[1].InstallationID | Should-Be 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListReportServersInDatabase'
            } -Times 1
        }
    }

    Context 'When there are no installations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Length          = 0
                    InstallationIDs = @()
                    MachineNames    = @()
                    InstanceNames   = @()
                    IsInitialized   = @()
                }
            }
        }

        It 'Should return an empty result' {
            $result = $mockCimInstance | Get-SqlDscRSDatabaseInstallation

            $result | Should-BeFalsy

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method ListReportServersInDatabase() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Get-SqlDscRSDatabaseInstallation } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSDI0001,Get-SqlDscRSDatabaseInstallation'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            # The CIM method returns GUIDs without braces
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Length          = 1
                    InstallationIDs = @('d4e5f6a7-b8c9-0123-4567-890abcdef012')
                    MachineNames    = @('SERVER1')
                    InstanceNames   = @('SSRS')
                    IsInitialized   = @($true)
                }
            }
        }

        It 'Should get database installation information' {
            $result = Get-SqlDscRSDatabaseInstallation -Configuration $mockCimInstance

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 1
            $result.InstallationID | Should-Be 'd4e5f6a7-b8c9-0123-4567-890abcdef012'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
