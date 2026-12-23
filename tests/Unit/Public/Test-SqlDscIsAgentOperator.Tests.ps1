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
            $result = Test-SqlDscIsAgentOperator -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [-Refresh] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscIsAgentOperator').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When command has correct parameter properties' {
        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsAgentOperator').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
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
