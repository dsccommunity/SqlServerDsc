[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Assert-ManagedServiceType' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Assert-ManagedServiceType').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Assert-ManagedServiceType'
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
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Assert-ManagedServiceType'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServiceObject')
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

    Context 'When the service type cannot be converted' {
        BeforeAll {
            Mock -CommandName ConvertFrom-ManagedServiceType -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $mockService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockService.Type = 'SqlServer'

                Set-StrictMode -Version 1.0
                $null = { Assert-ManagedServiceType -ServiceObject $mockService -ServiceType 'DatabaseEngine' } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When types match' {
        BeforeAll {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Type = 'SqlServer'

            Mock -CommandName ConvertFrom-ManagedServiceType -MockWith {
                return 'DatabaseEngine'
            }
        }

        It 'Should not throw an exception' {
            $_.MockServiceObject = $mockServiceObject

            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = $MockServiceObject |
                    Assert-ManagedServiceType -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
            }
        }
    }

    Context 'When the types mismatch' {
        BeforeAll {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Type = 'SqlServer'

            Mock -CommandName ConvertFrom-ManagedServiceType -MockWith {
                return 'DatabaseEngine'
            }
        }

        Context 'When passing Stop for parameter ErrorAction' {
            It 'Should throw the correct error' {
                $_.MockServiceObject = $mockServiceObject

                InModuleScope -Parameter $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.ManagedServiceType_Assert_WrongServiceType -f 'SqlServerAgent', 'DatabaseEngine'

                    $null = {
                        $MockServiceObject |
                            Assert-ManagedServiceType -ServiceType 'SqlServerAgent' -ErrorAction 'Stop'
                    } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }

        Context 'When passing SilentlyContinue for parameter ErrorAction' {
            It 'Should still throw a termination error' {
                $_.MockServiceObject = $mockServiceObject

                InModuleScope -Parameter $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.ManagedServiceType_Assert_WrongServiceType -f 'SqlServerAgent', 'DatabaseEngine'

                    $null = {
                        $MockServiceObject |
                            Assert-ManagedServiceType -ServiceType 'SqlServerAgent' -ErrorAction 'SilentlyContinue'
                    } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }
    }
}
