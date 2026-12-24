[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscAgentAlert' -Tag 'Public' {
    Context 'When Get-AgentAlertObject fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-AgentAlertObject -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscAgentAlert -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the alert collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Add-Member -InputObject $mockServer.JobServer.Alerts -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscAgentAlert -ServerObject $mockServer -Name 'Sales' -Refresh -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Refresh failed*'
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Remove-SqlDscAgentAlert').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Remove-SqlDscAgentAlert'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Remove-SqlDscAgentAlert'
                MockParameterSetName   = 'AlertObject'
                MockExpectedParameters = '-AlertObject <Alert> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Remove-SqlDscAgentAlert'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Remove-SqlDscAgentAlert'
                MockParameterSetName           = 'AlertObject'
                MockExpectedPipelineParameters = @('AlertObject')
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
            $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscAgentAlert').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    Context 'When removing alert using ServerObject parameter set' {
        BeforeAll {
            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Set up the hierarchy
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'

            # Add Parent properties to establish the hierarchy
            $script:mockAlert | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force

            Mock -CommandName 'Get-AgentAlertObject' -MockWith { return $script:mockAlert }
        }

        It 'Should remove alert successfully' {
            $null = Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Force

            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -Times 1
        }

        It 'Should refresh server object when Refresh is specified' {
            $null = Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Refresh -Force

            # Verify that Refresh was called on the Alerts collection
            # This would need to be mocked more specifically to verify the call
        }
    }

    Context 'When removing alert using AlertObject parameter set' {
        BeforeAll {
            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Set up the hierarchy
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force

            # Mock alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'

            # Add Parent property to establish the hierarchy
            $script:mockAlert | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
        }

        It 'Should remove alert using AlertObject parameter' {
            $null = Remove-SqlDscAgentAlert -AlertObject $script:mockAlert -Force
        }
    }

    Context 'When alert does not exist' {
        BeforeAll {
            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer

            Mock -CommandName 'Get-AgentAlertObject'
        }

        It 'Should not throw error when alert does not exist' {
            $null = Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'NonExistentAlert' -Force

            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -Times 1
        }
    }

    Context 'When removal fails' {
        BeforeAll {
            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Set up the hierarchy
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock alert object that will fail on Drop using SMO stub types
            $script:mockFailingAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockFailingAlert.Name = 'TestAlert'

            # Add Parent properties to establish the hierarchy
            $script:mockFailingAlert | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force

            Mock -CommandName 'Get-AgentAlertObject' -MockWith { return $script:mockFailingAlert }

            # Mock the Drop method to throw an error
            $script:mockFailingAlert | Add-Member -MemberType ScriptMethod -Name 'Drop' -Value { throw 'Removal failed' } -Force
        }

        It 'Should throw correct error when removal fails' {
            $errorRecord = { Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Force } |
                Should-Throw

            $errorRecord.Exception.Message | Should-BeLikeString '*Failed to remove*TestAlert*'
            $errorRecord.Exception | Should-HaveType ([System.InvalidOperationException])
            $errorRecord.FullyQualifiedErrorId | Should-Be 'RSAA0005,Remove-SqlDscAgentAlert'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Set up the hierarchy
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'

            # Add Parent properties to establish the hierarchy
            $script:mockAlert | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force

            Mock -CommandName 'Get-AgentAlertObject' -MockWith { return $script:mockAlert }
        }

        It 'Should not remove alert when WhatIf is specified' {
            $null = Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -WhatIf

            # The Drop method should not be called with WhatIf
            # This would need more sophisticated mocking to verify
        }
    }

    Context 'When Force parameter affects confirmation' {
        BeforeAll {
            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.InstanceName = 'TestInstance'

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Set up the hierarchy
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'

            # Add Parent properties to establish the hierarchy
            $script:mockAlert | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockJobServer -Force
            $script:mockJobServer | Add-Member -MemberType NoteProperty -Name 'Parent' -Value $script:mockServerObject -Force

            Mock -CommandName 'Get-AgentAlertObject' -MockWith { return $script:mockAlert }
        }

        It 'Should remove alert without confirmation when Force is specified' {
            # This test verifies that Force parameter works, but full confirmation testing
            # would require more complex mocking of the confirmation system
            $null = Remove-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Force
        }
    }
}
