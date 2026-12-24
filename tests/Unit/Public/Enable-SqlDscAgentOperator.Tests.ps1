[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Enable-SqlDscAgentOperator' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::new($mockFirstServer.JobServer, 'Sales')
            $mockFirstServer.JobServer.Operators.Add($mockFirstOperator)
            $mockThirdOperator = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::new($mockThirdServer.JobServer, 'Sales')
            $mockThirdServer.JobServer.Operators.Add($mockThirdOperator)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Enable-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].TargetObject | Should-Be 'Sales'
            $mockFirstServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
            $mockSecondServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
            $mockThirdServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
            $mockFirstOperator.Enabled | Should-BeTrue
            $mockThirdOperator.Enabled | Should-BeTrue
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockError = {
                $mockServers | Enable-SqlDscAgentOperator -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.TargetObject | Should-Be 'Sales'
            $mockFirstServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 1
            $mockSecondServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
            $mockThirdServer.JobServer.MockOperatorMethodAlterCalled | Should-Be 0
            $mockFirstOperator.Enabled | Should-BeTrue
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Enable-SqlDscAgentOperator').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Enable-SqlDscAgentOperator'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Enable-SqlDscAgentOperator'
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
                MockCommandName                = 'Enable-SqlDscAgentOperator'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Enable-SqlDscAgentOperator'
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
            $mockCmdletBinding = (Get-Command -Name 'Enable-SqlDscAgentOperator').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage "*Failed to enable SQL Agent Operator 'TestOperator'*"
        }
    }
}
