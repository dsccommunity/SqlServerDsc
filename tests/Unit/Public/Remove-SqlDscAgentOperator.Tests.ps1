[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscAgentOperator' -Tag 'Public' {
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

        It 'Should report the error and remove the operator from the second server' {
            $records = @($mockServers | Remove-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            ($commandErrors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GAOO0001'
            $commandErrors[0].Exception.Message | Should-Be $expectedMessage
            $commandErrors[0].TargetObject | Should-Be 'Sales'
            $result.Count | Should-Be 0
            $mockServerWithObject.JobServer.MockOperatorMethodDropCalled | Should-Be 1
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Remove-SqlDscAgentOperator').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Remove-SqlDscAgentOperator'
                MockParameterSetName   = 'ByName'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Remove-SqlDscAgentOperator'
                MockParameterSetName   = 'ByObject'
                MockExpectedParameters = '-OperatorObject <Operator> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use ByName as the default parameter set' {
            (Get-Command -Name 'Remove-SqlDscAgentOperator').DefaultParameterSet | Should-Be 'ByName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Remove-SqlDscAgentOperator'
                MockParameterSetName           = 'ByName'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Remove-SqlDscAgentOperator'
                MockParameterSetName           = 'ByObject'
                MockExpectedPipelineParameters = @('OperatorObject')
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscAgentOperator').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    Context 'When removing operator using ByName parameter set' {
        BeforeAll {
            # Mock existing operator
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'

            # Mock operator collection with existing operator
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $script:mockOperatorCollection.Add($script:mockOperator)

            # Mock JobServer object with mock refresh method
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection
            $script:mockOperatorCollection | Add-Member -MemberType ScriptMethod -Name 'Refresh' -Value { } -Force

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
            $script:mockServerObject.InstanceName = 'TestInstance'

            $script:mockMethodDropCallCount = 0
            $script:mockOperator | Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                $script:mockMethodDropCallCount++
            } -Force

            # Add Parent properties to establish the hierarchy
            $script:mockOperator | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force
        }

        It 'Should remove operator when it exists' {
            $script:mockMethodDropCallCount = 0

            Mock -CommandName 'Get-AgentOperatorObject' -MockWith { return $script:mockOperator }

            $null = Remove-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'TestOperator'

            $script:mockMethodDropCallCount | Should-Be 1
        }

        It 'Should throw when operator does not exist and ErrorAction is Stop' {
            $null = { Remove-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'NonExistentOperator' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage "*NonExistentOperator*not found*"
        }

        It 'Should not throw when using SilentlyContinue and operator does not exist' {
            $null = Remove-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'NonExistentOperator' -ErrorAction 'SilentlyContinue'
        }

        Context 'When using parameter WhatIf' {
            It 'Should not call Drop method when using WhatIf' {
                $script:mockMethodDropCallCount = 0

                $null = Remove-SqlDscAgentOperator -WhatIf -ServerObject $script:mockServerObject -Name 'TestOperator'

                $script:mockMethodDropCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should remove operator using pipeline input' {
                $script:mockMethodDropCallCount = 0

                $script:mockServerObject | Remove-SqlDscAgentOperator -Force -Name 'TestOperator'

                $script:mockMethodDropCallCount | Should-Be 1
            }
        }
    }

    Context 'When removing operator using ByObject parameter set' {
        BeforeAll {
            # Mock existing operator with parent hierarchy
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Set up parent hierarchy
            $script:mockOperator.Parent = $script:mockJobServer
            $script:mockJobServer.Parent = $script:mockServerObject

            $script:mockMethodDropCallCount = 0
            $script:mockOperator | Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                $script:mockMethodDropCallCount++
            } -Force
        }

        It 'Should remove operator when using operator object' {
            $script:mockMethodDropCallCount = 0

            $null = Remove-SqlDscAgentOperator -Force -OperatorObject $script:mockOperator

            $script:mockMethodDropCallCount | Should-Be 1
        }

        Context 'When passing parameter OperatorObject over the pipeline' {
            It 'Should remove operator using pipeline input' {
                $script:mockMethodDropCallCount = 0

                $script:mockOperator | Remove-SqlDscAgentOperator -Force

                $script:mockMethodDropCallCount | Should-Be 1
            }
        }
    }

    Context 'When remove operation fails' {
        BeforeAll {
            # Mock existing operator
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'

            # Mock operator collection with existing operator
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $script:mockOperatorCollection.Add($script:mockOperator)

            # Mock JobServer object with mock refresh method
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection
            $script:mockOperatorCollection | Add-Member -MemberType ScriptMethod -Name 'Refresh' -Value { } -Force

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Set up parent hierarchy
            $script:mockOperator.Parent = $script:mockJobServer
            $script:mockJobServer.Parent = $script:mockServerObject

            $script:mockOperator | Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                throw 'Mocked drop failure'
            } -Force
        }

        It 'Should throw when drop operation fails' {
            $null = { Remove-SqlDscAgentOperator -Force -ServerObject $script:mockServerObject -Name 'TestOperator' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Failed to remove SQL Agent Operator ''TestOperator''*'
        }
    }
}
