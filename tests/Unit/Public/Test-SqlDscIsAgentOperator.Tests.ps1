[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsAgentOperator' -Tag 'Public' {
    Context 'When Get-AgentOperatorObject fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $mockResult = @(Test-SqlDscIsAgentOperator -ServerObject $mockServer -Name 'Sales' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Lookup failed'
            $mockResult[1] | Should-BeFalse
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-SqlDscIsAgentOperator').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscIsAgentOperator'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [-Refresh] [<CommonParameters>]'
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
                MockCommandName                = 'Test-SqlDscIsAgentOperator'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('ServerObject')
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
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscIsAgentOperator').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }

    Context 'When testing operator existence' {
        BeforeAll {
            # Mock existing operator
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        }

        It 'Should return true when operator exists' {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                return $script:mockOperator
            }

            $result = Test-SqlDscIsAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator'

            $result | Should-BeTrue
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        It 'Should return false when operator does not exist' {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                return $null
            }

            $result = Test-SqlDscIsAgentOperator -ServerObject $script:mockServerObject -Name 'NonExistentOperator'

            $result | Should-BeFalse
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        Context 'When using pipeline input' {
            It 'Should return true when operator exists using pipeline input' {
                Mock -CommandName Get-AgentOperatorObject -MockWith {
                    return $script:mockOperator
                }

                $result = $script:mockServerObject | Test-SqlDscIsAgentOperator -Name 'TestOperator'

                $result | Should-BeTrue
                Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
            }
        }

        Context 'When using Refresh parameter' {
            It 'Should return true when operator exists' {
                Mock -CommandName Get-AgentOperatorObject -MockWith {
                    return $script:mockOperator
                }

                $result = Test-SqlDscIsAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -Refresh

                $result | Should-BeTrue
                Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
            }
        }
    }
}
