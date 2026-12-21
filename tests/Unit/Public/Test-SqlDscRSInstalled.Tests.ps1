[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSInstalled' {
    Context 'When the instance is found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstallFolder = 'C:\Program Files\Microsoft SQL Server Reporting Services'
                }
            }
        }

        It 'Should return $true when the instance exists' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS'
            } -Scope It -Times 1
        }
    }

    Context 'When the instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return $null
            }
        }

        It 'Should return $false when the instance does not exist' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeFalse

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS'
            } -Scope It -Times 1
        }
    }
}
