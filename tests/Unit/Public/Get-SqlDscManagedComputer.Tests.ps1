[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscManagedComputer' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscManagedComputer').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscManagedComputer'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[[-ServerName] <string>] [<CommonParameters>]'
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscManagedComputer').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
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
