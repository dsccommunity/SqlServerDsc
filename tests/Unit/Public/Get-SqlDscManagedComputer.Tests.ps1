[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscManagedComputer' -Tag 'Public' {
    Context 'When creating a managed computer fails' {
        BeforeAll {
            Mock -CommandName New-Object -MockWith {
                throw 'Lookup failed'
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscManagedComputer -ServerName 'TestServer' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When getting the current managed computer' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer'
            } -MockWith {
                return 'MockManagedComputer'
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputer

            $result | Should-Be 'MockManagedComputer'

            Should-Invoke -CommandName New-Object -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting the specified managed computer' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer' `
                -and $ArgumentList -eq 'localhost'
            } -MockWith {
                return 'MockManagedComputer'
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputer -ServerName 'localhost'

            $result | Should-Be 'MockManagedComputer'

            Should-Invoke -CommandName New-Object -Exactly -Scope It -Times 1
        }
    }
}
