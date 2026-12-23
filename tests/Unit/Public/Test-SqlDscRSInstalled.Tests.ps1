[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSInstalled' {
    Context 'When Get-SqlDscRSSetupConfiguration fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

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
