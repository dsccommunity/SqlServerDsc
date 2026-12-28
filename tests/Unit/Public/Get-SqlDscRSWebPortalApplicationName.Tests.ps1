[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSWebPortalApplicationName' {
    Context 'When the version lookup fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscRSWebPortalApplicationName -SetupConfiguration @{ InstanceName = 'SSRS' } } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscRSWebPortalApplicationName').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName   = 'BySetupConfiguration'
                MockExpectedParameters = '[-SetupConfiguration] <Object> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName   = 'ByVersion'
                MockExpectedParameters = '-Version <version> [<CommonParameters>]'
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

        It 'Should use ByVersion as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscRSWebPortalApplicationName').DefaultParameterSet | Should-Be 'ByVersion'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName           = 'BySetupConfiguration'
                MockExpectedPipelineParameters = @('SetupConfiguration')
            }
            @{
                MockCommandName                = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName           = 'ByVersion'
                MockExpectedPipelineParameters = @('Version')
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSWebPortalApplicationName').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When the version is supplied directly' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return ReportManager for version 12 without looking up the version' {
            $mockResult = Get-SqlDscRSWebPortalApplicationName -Version ([System.Version] '12.0.4100.0')

            $mockResult | Should-Be 'ReportManager'
            Should-NotInvoke -CommandName Get-SqlDscRSVersion
        }

        It 'Should return ReportServerWebApp for version 13 without looking up the version' {
            $mockResult = [System.Version] '13.0.4001.0' | Get-SqlDscRSWebPortalApplicationName

            $mockResult | Should-Be 'ReportServerWebApp'
            Should-NotInvoke -CommandName Get-SqlDscRSVersion
        }
    }

    Context 'When the setup object includes CurrentVersion' {
        BeforeAll {
            $mockSetupConfiguration = [PSCustomObject] @{ CurrentVersion = '15.0.1100.0' }

            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] $SetupConfiguration.CurrentVersion
            }
        }

        It 'Should use the version from the setup object' {
            $mockResult = $mockSetupConfiguration | Get-SqlDscRSWebPortalApplicationName

            $mockResult | Should-Be 'ReportServerWebApp'
            Should-Invoke -CommandName Get-SqlDscRSVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                $SetupConfiguration -eq $mockSetupConfiguration
            }
        }
    }

    Context 'When Get-SqlDscRSVersion returns no version' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return no application name' {
            $mockSetupConfiguration = [PSCustomObject] @{ CurrentVersion = $null }

            $mockResult = Get-SqlDscRSWebPortalApplicationName -SetupConfiguration $mockSetupConfiguration

            $mockResult | Should-BeNull
        }
    }
}
