[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscAgentOperator' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::new($mockFirstServer.JobServer, 'Sales')
            $mockThirdOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::new($mockThirdServer.JobServer, 'Sales')

            Mock -CommandName Get-AgentOperatorObject -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstOperator
                }

                return $mockThirdOperator
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Disable-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 3 -Scope It
            $mockFirstServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
            $mockSecondServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
            $mockThirdServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $null = {
                $mockServers | Disable-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-AgentOperatorObject -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
            $mockSecondServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
            $mockThirdServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Disable-SqlDscAgentOperator').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Disable-SqlDscAgentOperator'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Disable-SqlDscAgentOperator'
                MockParameterSetName   = 'OperatorObject'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Disable-SqlDscAgentOperator'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Disable-SqlDscAgentOperator'
                MockParameterSetName           = 'OperatorObject'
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
            $mockCmdletBinding = (Get-Command -Name 'Disable-SqlDscAgentOperator').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    Context 'When disabling an operator using ServerObject parameter set' {
        BeforeAll {
            # Mock operator object
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $true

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

        It 'Should disable the operator successfully' {
            Disable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -Force

            $script:mockOperator.Enabled | Should-BeFalse
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        It 'Should disable the operator with Refresh parameter' {
            Disable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -Refresh -Force

            $script:mockOperator.Enabled | Should-BeFalse
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should use pipeline input for ServerObject' {
            $script:mockServerObject | Disable-SqlDscAgentOperator -Name 'TestOperator' -Force

            $script:mockOperator.Enabled | Should-BeFalse
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }

        It 'Should throw when operator cannot be found' {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                throw 'Operator not found'
            }

            $null = { Disable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'NonExistentOperator' -Force } |
                Should-Throw -ExceptionMessage 'Operator not found'
        }

        It 'Should support WhatIf' {
            $script:mockOperator.Enabled = $true

            Disable-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator' -WhatIf

            $script:mockOperator.Enabled | Should-BeTrue
            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Scope It -Times 1
        }
    }

    Context 'When disabling an operator using OperatorObject parameter set' {
        BeforeAll {
            # Mock operator object
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $true

            # Mock parent objects for verbose messages
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'
            $script:mockJobServer.Parent = $script:mockServerObject
            $script:mockOperator.Parent = $script:mockJobServer
        }

        It 'Should disable the operator successfully using OperatorObject' {
            Disable-SqlDscAgentOperator -OperatorObject $script:mockOperator -Force

            $script:mockOperator.Enabled | Should-BeFalse
        }

        It 'Should use pipeline input for OperatorObject' {
            $script:mockOperator.Enabled = $true

            $script:mockOperator | Disable-SqlDscAgentOperator -Force

            $script:mockOperator.Enabled | Should-BeFalse
        }

        It 'Should support WhatIf with OperatorObject' {
            $script:mockOperator.Enabled = $true

            Disable-SqlDscAgentOperator -OperatorObject $script:mockOperator -WhatIf

            $script:mockOperator.Enabled | Should-BeTrue
        }
    }

    Context 'When disabling an operator fails' {
        BeforeAll {
            # Mock operator object that will fail to alter
            $script:mockOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator.Name = 'TestOperator'
            $script:mockOperator.EmailAddress = 'test@contoso.com'
            $script:mockOperator.Enabled = $true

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

        It 'Should throw terminating error when disabling fails' {
            $null = { Disable-SqlDscAgentOperator -OperatorObject $script:mockOperator -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage "*Failed to disable SQL Agent Operator 'TestOperator'*"
        }
    }
}
