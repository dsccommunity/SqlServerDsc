[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscAgentAlert' -Tag 'Public' {
    Context 'When Get-AgentAlertObject fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-AgentAlertObject -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscAgentAlert -ServerObject $mockServer -Name 'Sales' -Severity 16 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    BeforeDiscovery {
        $alertInputs = @(
            @{ InputDescription = 'alert name'; FindByName = $true }
            @{ InputDescription = 'alert object'; FindByName = $false }
        )

        $alertProperties = @(
            @{ PropertyName = 'Severity' }
            @{ PropertyName = 'MessageId' }
        )
    }

    Context 'When validating alert updates by <InputDescription>' -ForEach $alertInputs {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $mockServer.JobServer = $mockJobServer
            $mockJobServer.Parent = $mockServer
            $mockJobServer.Alerts = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockJobServer, 'Sales')

            $alertParameters = @{
                Force    = $true
                PassThru = $true
            }

            if ($FindByName)
            {
                $inputObject = $mockServer
                $alertParameters.Name = 'Sales'
            }
            else
            {
                $inputObject = $mockAlert
            }

            Mock -CommandName Get-AgentAlertObject -MockWith { return $mockAlert }
        }

        Context 'When Severity and MessageId are both specified' {
            It 'Should let a typed catch handle the invalid arguments with ErrorAction Stop' {
                $alertError = $null
                $alertOutput = [System.Collections.Generic.List[object]]::new()
                $invalidParameters = @{
                    Severity  = 12
                    MessageId = 50001
                }

                try
                {
                    @($inputObject, $inputObject) | Set-SqlDscAgentAlert @alertParameters @invalidParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $alertOutput.Add($_) }
                }
                catch [System.ArgumentException]
                {
                    $alertError = $_
                }

                $alertError.FullyQualifiedErrorId | Should-Be 'Parameters,Set-SqlDscAgentAlert'
                $alertError.Exception.Message | Should-BeLikeString '*(DRC0010)*'
                $alertOutput.Count | Should-Be 0
                Should-NotInvoke -CommandName Get-AgentAlertObject
                $mockJobServer.MockAlertMethodAlterCalled | Should-Be 0
            }
        }

        Context 'When the update sets one property to zero' {
            It 'Should apply zero to <PropertyName> and return the updated alert' -ForEach $alertProperties {
                $mockAlert.$PropertyName = 14
                $changes = @{ $PropertyName = 0 }

                $result = @($inputObject | Set-SqlDscAgentAlert @alertParameters @changes)

                $result.Count | Should-Be 1
                $result[0] | Should-Be $mockAlert
                $mockAlert.$PropertyName | Should-Be 0
                $mockJobServer.MockAlertMethodAlterCalled | Should-Be 1
            }
        }
    }

    Context 'When invalid arguments are used with an empty pipeline' {
        BeforeAll {
            Mock -CommandName Get-AgentAlertObject
        }

        It 'Should reject the shared arguments before receiving pipeline input' {
            $failure = { @() | Set-SqlDscAgentAlert -Name 'Sales' -Severity 12 -MessageId 50001 -Force -PassThru } | Should-Throw

            $failure.FullyQualifiedErrorId | Should-Be 'Parameters,Set-SqlDscAgentAlert'
            Should-NotInvoke -CommandName Get-AgentAlertObject
        }
    }

    Context 'When the Alerts collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Add-Member -InputObject $mockServer.JobServer.Alerts -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }
        }

        It 'Should stop before using stale metadata' {
            $null = { Set-SqlDscAgentAlert -ServerObject $mockServer -Name 'Sales' -Refresh -Severity 16 -Force } |
                Should-Throw -ExceptionMessage '*Refresh failed*'
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscAgentAlert').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscAgentAlert'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Severity <int>] [-MessageId <int>] [-PassThru] [-Refresh] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscAgentAlert'
                MockParameterSetName   = 'AlertObject'
                MockExpectedParameters = '-AlertObject <Alert> [-Severity <int>] [-MessageId <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Set-SqlDscAgentAlert'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Set-SqlDscAgentAlert'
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
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscAgentAlert').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Set-SqlDscAgentAlert'
                MockParameterName = 'Severity'
                MockMinimum       = 0
                MockMaximum       = 25
            }
            @{
                MockCommandName   = 'Set-SqlDscAgentAlert'
                MockParameterName = 'MessageId'
                MockMinimum       = 0
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscAgentAlert').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Alert')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When updating alert using ServerObject parameter set' {
        BeforeAll {
            # Mock the alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 14
            $script:mockAlert.MessageId = 0

            # Mock alert collection using SMO stub types with refresh tracking
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:refreshCalled = $false
            $script:mockAlertCollection | Add-Member -MemberType ScriptMethod -Name 'Refresh' -Value { $script:refreshCalled = $true } -Force

            # Mock the JobServer using SMO stub types
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer

            Mock -CommandName 'Get-AgentAlertObject' -MockWith { return $script:mockAlert }
        }

        BeforeEach {
            # Reset the refresh tracking before each test
            $script:refreshCalled = $false
        }

        It 'Should update alert severity successfully' {
            $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

            Should-Invoke -CommandName 'Get-AgentAlertObject' -Exactly -Times 1 -Scope It
            $script:mockAlert.Severity | Should-Be 16
            $script:mockAlert.MessageId | Should-Be 0
        }

        It 'Should set MessageId to 0 when updating Severity to ensure no conflicts' {
            # Set up alert with existing MessageId
            $script:mockAlert.Severity = 0
            $script:mockAlert.MessageId = 12345

            $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

            $script:mockAlert.Severity | Should-Be 16
            $script:mockAlert.MessageId | Should-Be 0
        }

        It 'Should set Severity to 0 when updating MessageId to ensure no conflicts' {
            # Set up alert with existing Severity
            $script:mockAlert.Severity = 15
            $script:mockAlert.MessageId = 0

            $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001 -Force

            $script:mockAlert.MessageId | Should-Be 50001
            $script:mockAlert.Severity | Should-Be 0
        }

        It 'Should call Alter method when changes are made' {
            $script:alterCalled = $false
            $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

            # Set initial values different from what we'll set
            $script:mockAlert.Severity = 10
            $script:mockAlert.MessageId = 0

            $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

            $script:alterCalled | Should-BeTrue
        }

        Context 'When using PassThru parameter' {
            It 'Should update alert message ID successfully' {
                $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001 -Force

                $script:mockAlert.MessageId | Should-Be 50001
                $script:mockAlert.Severity | Should-Be 0  # Should be set to 0 to avoid conflicts
            }

            It 'Should return alert object' {
                $result = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force -PassThru

                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Agent.Alert])
                $result.Name | Should-Be 'TestAlert'
                $result.Severity | Should-Be 16
            }

            It 'Should not return alert object without PassThru' {
                $result = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

                $result | Should-BeFalsy
            }
        }

        Context 'When Refresh is not specified' {
            It 'Should not refresh server object when Refresh is not specified' {
                $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

                $script:refreshCalled | Should-BeFalse
            }
        }

        Context 'When testing change detection logic' {
            It 'Should detect changes when Severity is different' {
                $script:alterCalled = $false
                $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

                # Set up alert with different severity
                $script:mockAlert.Severity = 10
                $script:mockAlert.MessageId = 0

                $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force

                $script:alterCalled | Should-BeTrue
                $script:mockAlert.Severity | Should-Be 16
                $script:mockAlert.MessageId | Should-Be 0  # Should be reset to 0
            }

            It 'Should detect changes when MessageId is different' {
                $script:alterCalled = $false
                $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

                # Set up alert with different message ID
                $script:mockAlert.Severity = 0
                $script:mockAlert.MessageId = 12345

                $null = Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001 -Force

                $script:alterCalled | Should-BeTrue
                $script:mockAlert.MessageId | Should-Be 50001
                $script:mockAlert.Severity | Should-Be 0  # Should be reset to 0
            }
        }
    }

    Context 'When updating alert using AlertObject parameter set' {
        BeforeAll {
            # Mock the alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 14
            $script:mockAlert.MessageId = 0
        }

        It 'Should update alert using AlertObject parameter' {
            $null = Set-SqlDscAgentAlert -AlertObject $script:mockAlert -Severity 16 -Force

            $script:mockAlert.Severity | Should-Be 16
            $script:mockAlert.MessageId | Should-Be 0
        }

        It 'Should set MessageId to 0 when updating Severity using AlertObject' {
            # Set up alert with existing MessageId
            $script:mockAlert.Severity = 10
            $script:mockAlert.MessageId = 12345

            $null = Set-SqlDscAgentAlert -AlertObject $script:mockAlert -Severity 16 -Force

            $script:mockAlert.Severity | Should-Be 16
            $script:mockAlert.MessageId | Should-Be 0
        }

        It 'Should set Severity to 0 when updating MessageId using AlertObject' {
            # Set up alert with existing Severity
            $script:mockAlert.Severity = 15
            $script:mockAlert.MessageId = 0

            $null = Set-SqlDscAgentAlert -AlertObject $script:mockAlert -MessageId 50001 -Force

            $script:mockAlert.MessageId | Should-Be 50001
            $script:mockAlert.Severity | Should-Be 0
        }

        It 'Should call Alter method when changes are made using AlertObject' {
            $script:alterCalled = $false
            $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

            # Set initial values different from what we'll set
            $script:mockAlert.Severity = 10
            $script:mockAlert.MessageId = 0

            $null = Set-SqlDscAgentAlert -AlertObject $script:mockAlert -Severity 16 -Force

            $script:alterCalled | Should-BeTrue
        }
    }

    Context 'When alert does not exist' {
        BeforeAll {
            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            Mock -CommandName 'Get-AgentAlertObject' -ModuleName $script:moduleName
        }

        It 'Should throw error when alert does not exist' {
            $null = { Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'NonExistentAlert' -Severity 16 -Force } |
                Should-Throw -ExceptionMessage '*was not found*'
        }
    }

    Context 'When no changes are needed' {
        BeforeAll {
            # Mock the alert object using SMO stub types
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert.Name = 'TestAlert'
            $script:mockAlert.Severity = 14
            $script:mockAlert.MessageId = 0

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            Mock -CommandName 'Get-AgentAlertObject' -ModuleName $script:moduleName -MockWith { return $script:mockAlert }
        }

        It 'Should not call Alter when Severity is already correct' {
            $script:alterCalled = $false
            $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

            # Set up alert with the same severity we're going to set
            $script:mockAlert.Severity = 14
            $script:mockAlert.MessageId = 0

            Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 14 -Force

            $script:alterCalled | Should-BeFalse
        }

        It 'Should not call Alter when MessageId is already correct' {
            $script:alterCalled = $false
            $script:mockAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { $script:alterCalled = $true } -Force

            # Set up alert with the same message ID we're going to set
            $script:mockAlert.Severity = 0
            $script:mockAlert.MessageId = 50001

            Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001 -Force

            $script:alterCalled | Should-BeFalse
        }
    }

    Context 'When update fails' {
        BeforeAll {
            # Mock the alert object that will fail on Alter using SMO stub types
            $script:mockFailingAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockFailingAlert.Name = 'TestAlert'
            $script:mockFailingAlert.Severity = 14
            $script:mockFailingAlert.MessageId = 0
            # Mock the Alter method to throw an exception
            $script:mockFailingAlert | Add-Member -MemberType ScriptMethod -Name 'Alter' -Value { throw 'Update failed' } -Force

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()

            Mock -CommandName 'Get-AgentAlertObject' -ModuleName $script:moduleName -MockWith { return $script:mockFailingAlert }
        }

        It 'Should throw error when update fails' {
            $null = { Set-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -Force } |
                Should-Throw -ExceptionMessage '*Failed to update*'
        }
    }
}
