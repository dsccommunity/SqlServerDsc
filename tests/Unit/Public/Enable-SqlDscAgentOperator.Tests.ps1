[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Enable-SqlDscAgentOperator' -Tag 'Public' {
    Context 'When the named operator is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            foreach ($mockServer in @($mockServerWithoutObject, $mockServerWithObject))
            {
                $mockServer.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::new()
                $mockServer.JobServer.Parent = $mockServer
                $mockServer.JobServer.Operators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            }

            $mockObject = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::new($mockServerWithObject.JobServer, 'Sales')
            $mockServerWithObject.JobServer.Operators.Add($mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.AgentOperator_NotFound }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscAgentOperator -Name 'Sales' -Force
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GAOO0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.Enabled | Should-BeFalse
            $mockServerWithObject.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing operator error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GAOO0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.Enabled | Should-BeFalse
            $mockServerWithObject.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObject'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'OperatorObject'
                ExpectedParameters = '-OperatorObject <Operator> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Enable-SqlDscAgentOperator').ParameterSets |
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
        It 'Should have ServerObject as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Enable-SqlDscAgentOperator').Parameters['ServerObject']
            $parameterInfo.ParameterSets['ServerObject'].IsMandatory | Should-BeTrue
        }

        It 'Should have OperatorObject as a mandatory parameter in OperatorObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Enable-SqlDscAgentOperator').Parameters['OperatorObject']
            $parameterInfo.ParameterSets['OperatorObject'].IsMandatory | Should-BeTrue
        }

        It 'Should have Name as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Enable-SqlDscAgentOperator').Parameters['Name']
            $parameterInfo.ParameterSets['ServerObject'].IsMandatory | Should-BeTrue
        }
    }

    Context 'When enabling an operator using ServerObject parameter set' {
        BeforeAll {
            # Mock operator object
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $false

            # Mock parent objects for verbose messages
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'
            $script:mockJobServer.Parent = $script:mockServerObject
            $script:mockOperator.Parent = $script:mockJobServer

            # Mock the Get-AgentOperatorObject function
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                return $script:mockOperator
            }
        }

        It 'Should enable the operator successfully' {
            Enable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -Force

            $script:mockOperator.Enabled | Should-BeTrue
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        It 'Should enable the operator with Refresh parameter' {
            Enable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -Refresh -Force

            $script:mockOperator.Enabled | Should-BeTrue
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should use pipeline input for ServerObject' {
            $script:mockServerObject | Enable-SqlDscAgentOperator -Name 'TestOperator' -Force

            $script:mockOperator.Enabled | Should-BeTrue
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        It 'Should support WhatIf' {
            $script:mockOperator.Enabled = $false

            Enable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -WhatIf

            $script:mockOperator.Enabled | Should-BeFalse
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }
    }

    Context 'When enabling an operator using OperatorObject parameter set' {
        BeforeAll {
            # Mock operator object
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $false

            # Mock parent objects for verbose messages
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'
            $script:mockJobServer.Parent = $script:mockServerObject
            $script:mockOperator.Parent = $script:mockJobServer
        }

        It 'Should enable the operator successfully using OperatorObject' {
            Enable-SqlDscAgentOperator -OperatorObject $script:mockOperator -Force

            $script:mockOperator.Enabled | Should-BeTrue
        }

        It 'Should use pipeline input for OperatorObject' {
            $script:mockOperator.Enabled = $false

            $script:mockOperator | Enable-SqlDscAgentOperator -Force

            $script:mockOperator.Enabled | Should-BeTrue
        }

        It 'Should support WhatIf with OperatorObject' {
            $script:mockOperator.Enabled = $false

            Enable-SqlDscAgentOperator -OperatorObject $script:mockOperator -WhatIf

            $script:mockOperator.Enabled | Should-BeFalse
        }
    }

    Context 'When enabling an operator fails' {
        BeforeAll {
            # Mock operator object that will fail to alter
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $false

            # Mock parent objects for verbose messages
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'
            $script:mockJobServer.Parent = $script:mockServerObject
            $script:mockOperator.Parent = $script:mockJobServer

            # Add a method to throw exception when Alter() is called
            $script:mockOperator | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                throw 'Failed to alter operator'
            } -Force
        }

        It 'Should throw terminating error when enabling fails' {
            $null = { Enable-SqlDscAgentOperator -OperatorObject $script:mockOperator -Force } |
                Should-Throw -ExceptionMessage "*Failed to enable SQL Agent Operator 'TestOperator'*"
        }
    }
}
