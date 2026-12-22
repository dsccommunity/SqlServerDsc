[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-SqlDscAgentOperator' -Tag 'Public' {
    BeforeAll {
        $mockOperatorName = 'TestOperator'
        $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
    }

    Context 'When operator exists' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                return $mockOperatorObject
            }
        }

        It 'Should not throw and not return anything when operator found' {
            $null = Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name $mockOperatorName
        }

        It 'Should call Get-AgentOperatorObject with correct parameters' {
            Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name $mockOperatorName

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and
                $Name -eq $mockOperatorName -and
                $ErrorAction -eq 'Stop'
            } -Times 1
        }
    }

    Context 'When operator does not exist' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $errorMessage = "The operator 'NonExistentOperator' does not exist on the instance 'TestInstance'."
                $exception = [System.InvalidOperationException]::new($errorMessage)
                $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                    $exception,
                    'GAOO0001',
                    [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                    'NonExistentOperator'
                )
                throw $errorRecord
            }
        }

        It 'Should throw a terminating error when operator not found' {
            $null = { Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name 'NonExistentOperator' } | Should-Throw -ExceptionMessage "*NonExistentOperator*does not exist*"
        }

        It 'Should call Get-AgentOperatorObject once before throwing error' {
            try
            {
                Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name 'NonExistentOperator'
            }
            catch
            {
                # Expected to throw
            }

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 1
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                return $mockOperatorObject
            }
        }

        It 'Should accept ServerObject from pipeline' {
            $null = $mockServerObject | Assert-SqlDscAgentOperator -Name $mockOperatorName
        }

        It 'Should call Get-AgentOperatorObject with correct parameters when using pipeline' {
            $mockServerObject | Assert-SqlDscAgentOperator -Name $mockOperatorName

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and
                $Name -eq $mockOperatorName -and
                $ErrorAction -eq 'Stop'
            } -Times 1
        }
    }
}
