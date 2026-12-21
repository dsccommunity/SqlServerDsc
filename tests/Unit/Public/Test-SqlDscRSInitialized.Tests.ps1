[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSInitialized' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscRSInitialized').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When Reporting Services is initialized' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                IsInitialized = $true
            }
        }

        It 'Should return $true' {
            $result = $mockCimInstance | Test-SqlDscRSInitialized

            $result | Should-BeTrue
        }
    }

    Context 'When Reporting Services is not initialized' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                IsInitialized = $false
            }
        }

        It 'Should return $false' {
            $result = $mockCimInstance | Test-SqlDscRSInitialized

            $result | Should-BeFalse
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                IsInitialized = $true
            }
        }

        It 'Should return the initialization status' {
            $result = Test-SqlDscRSInitialized -Configuration $mockCimInstance

            $result | Should-BeTrue
        }
    }
}
