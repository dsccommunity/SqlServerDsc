[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'ConvertTo-ManagedServiceType' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'ConvertTo-ManagedServiceType').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'ConvertTo-ManagedServiceType'
                MockParameterName  = 'ServiceType'
                MockExpectedValues = @(
                    'DatabaseEngine'
                    'SqlServerAgent'
                    'Search'
                    'IntegrationServices'
                    'AnalysisServices'
                    'ReportingServices'
                    'SQLServerBrowser'
                    'NotificationServices'
                )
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

                $mockOutputTypes = @((Get-Command -Name 'ConvertTo-ManagedServiceType').OutputType.Name)
                $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Wmi.ManagedServiceType')

                Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
            }
        }
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'ConvertTo-ManagedServiceType'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServiceType')
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }
    }

    Context 'When translating to managed service types' {
        BeforeDiscovery {
            $testCases = @(
                @{
                    MockServiceType  = 'DatabaseEngine'
                    MockExpectedType = 'SqlServer'
                }

                @{
                    MockServiceType  = 'SqlServerAgent'
                    MockExpectedType = 'SqlAgent'
                }

                @{
                    MockServiceType  = 'Search'
                    MockExpectedType = 'Search'
                }

                @{
                    MockServiceType  = 'IntegrationServices'
                    MockExpectedType = 'SqlServerIntegrationService'
                }

                @{
                    MockServiceType  = 'AnalysisServices'
                    MockExpectedType = 'AnalysisServer'
                }

                @{
                    MockServiceType  = 'ReportingServices'
                    MockExpectedType = 'ReportServer'
                }

                @{
                    MockServiceType  = 'SQLServerBrowser'
                    MockExpectedType = 'SqlBrowser'
                }

                @{
                    MockServiceType  = 'NotificationServices'
                    MockExpectedType = 'NotificationServer'
                }
            )
        }

        It 'Should properly map ''<MockServiceType>'' to managed service type ''<MockExpectedType>''' -ForEach $testCases {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                # Get the ManagedServiceType
                $managedServiceType = ConvertTo-ManagedServiceType -ServiceType $MockServiceType

                $managedServiceType | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Wmi.ManagedServiceType'
                $managedServiceType | Should-Be $MockExpectedType
            }
        }
    }

    Context 'When converting a type that is not supported' {
        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = 'Cannot validate argument on parameter ''ServiceType''. The argument "UnknownType" does not belong to the set "DatabaseEngine,SQLServerAgent,Search,IntegrationServices,AnalysisServices,ReportingServices,SQLServerBrowser,NotificationServices" specified by the ValidateSet attribute. Supply an argument that is in the set and then try the command again.'

                $null = { ConvertTo-ManagedServiceType -ServiceType 'UnknownType' -ErrorAction 'Stop' } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }
}
