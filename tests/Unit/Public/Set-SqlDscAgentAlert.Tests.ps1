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
            It 'Should reject the pipeline before looking up or altering an alert' {
                $result = Invoke-DefaultErrorAction -ScriptBlock {
                    @($inputObject, $inputObject) | Set-SqlDscAgentAlert @alertParameters -Severity 12 -MessageId 50001
                }

                $result.Errors.Count | Should-Be 1
                $result.Errors[0].FullyQualifiedErrorId | Should-Be 'Parameters,Set-SqlDscAgentAlert'
                $result.Errors[0].Exception.Message | Should-BeLikeString '*(DRC0010)*'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeTrue
                Should-NotInvoke -CommandName Get-AgentAlertObject
                $mockJobServer.MockAlertMethodAlterCalled | Should-Be 0
            }

            It 'Should let a typed catch handle the invalid arguments with ErrorAction Stop' {
                $alertError = $null
                $alertOutput = [System.Collections.Generic.List[object]]::new()
                $callerContinued = $false
                $invalidParameters = @{
                    Severity  = 12
                    MessageId = 50001
                }

                try
                {
                    @($inputObject, $inputObject) | Set-SqlDscAgentAlert @alertParameters @invalidParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $alertOutput.Add($_) }
                    $callerContinued = $true
                }
                catch [System.ArgumentException]
                {
                    $alertError = $_
                }

                $alertError.FullyQualifiedErrorId | Should-Be 'Parameters,Set-SqlDscAgentAlert'
                $alertError.Exception.Message | Should-BeLikeString '*(DRC0010)*'
                $alertOutput.Count | Should-Be 0
                $callerContinued | Should-BeFalse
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
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                @() | Set-SqlDscAgentAlert -Name 'Sales' -Severity 12 -MessageId 50001 -Force -PassThru
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'Parameters,Set-SqlDscAgentAlert'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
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
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObject'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Severity <int>] [-MessageId <int>] [-PassThru] [-Refresh] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'AlertObject'
                ExpectedParameters = '-AlertObject <Alert> [-Severity <int>] [-MessageId <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscAgentAlert').ParameterSets |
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
            $parameterInfo = (Get-Command -Name 'Set-SqlDscAgentAlert').Parameters['ServerObject']
            $serverObjectParameterSet = $parameterInfo.ParameterSets['ServerObject']
            $serverObjectParameterSet.IsMandatory | Should-BeTrue
        }

        It 'Should have AlertObject as a mandatory parameter in AlertObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscAgentAlert').Parameters['AlertObject']
            $alertObjectParameterSet = $parameterInfo.ParameterSets['AlertObject']
            $alertObjectParameterSet.IsMandatory | Should-BeTrue
        }
    }

    Context 'When validating parameter ranges' {
        It 'Should accept valid Severity values (0-25)' {
            $command = Get-Command -Name 'Set-SqlDscAgentAlert'
            $severityParam = $command.Parameters['Severity']
            $validateRangeAttribute = $severityParam.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $validateRangeAttribute.MinRange | Should-Be 0
            $validateRangeAttribute.MaxRange | Should-Be 25
        }

        It 'Should accept valid MessageId values (0-2147483647)' {
            $command = Get-Command -Name 'Set-SqlDscAgentAlert'
            $messageIdParam = $command.Parameters['MessageId']
            $validateRangeAttribute = $messageIdParam.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $validateRangeAttribute.MinRange | Should-Be 0
            $validateRangeAttribute.MaxRange | Should-Be 2147483647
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
