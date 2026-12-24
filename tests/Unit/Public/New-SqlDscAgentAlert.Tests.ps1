[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscAgentAlert' -Tag 'Public' {
    Context 'When Test-SqlDscIsAgentAlert fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Test-SqlDscIsAgentAlert -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { New-SqlDscAgentAlert -ServerObject $mockServer -Name 'Sales' -Severity 16 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When Severity and MessageId are both specified' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.JobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $alertParameters = @{
                Name      = 'Sales'
                Severity  = 12
                MessageId = 50001
                Force     = $true
                PassThru  = $true
            }

            Mock -CommandName Get-AgentAlertObject
        }

        It 'Should let a typed catch handle the invalid arguments with ErrorAction Stop' {
            $alertError = $null
            $alertOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                @($mockServer, $mockServer) | New-SqlDscAgentAlert @alertParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $alertOutput.Add($_) }
            }
            catch [System.ArgumentException]
            {
                $alertError = $_
            }

            $alertError.FullyQualifiedErrorId | Should-Be 'Parameters,New-SqlDscAgentAlert'
            $alertError.Exception.Message | Should-BeLikeString '*(DRC0010)*'
            $alertOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Get-AgentAlertObject
            $mockServer.JobServer.MockAlertMethodCreateCalled | Should-Be 0
        }

        It 'Should reject invalid arguments before receiving pipeline input' {
            $failure = { @() | New-SqlDscAgentAlert @alertParameters } | Should-Throw

            $failure.FullyQualifiedErrorId | Should-Be 'Parameters,New-SqlDscAgentAlert'
            Should-NotInvoke -CommandName Get-AgentAlertObject
            $mockServer.JobServer.MockAlertMethodCreateCalled | Should-Be 0
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'New-SqlDscAgentAlert').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscAgentAlert'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-Name] <String> [[-Severity] <int>] [[-MessageId] <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'New-SqlDscAgentAlert'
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscAgentAlert').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'New-SqlDscAgentAlert'
                MockParameterName = 'Severity'
                MockMinimum       = 0
                MockMaximum       = 25
            }
            @{
                MockCommandName   = 'New-SqlDscAgentAlert'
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
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscAgentAlert').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Alert')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When creating a new alert' {
        BeforeAll {
            # Mock alert collection (empty for new alert creation)
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()

            # Mock the JobServer using SMO stub types
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object using SMO stub types
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock the alert object that will be created
            $script:mockNewAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockNewAlert.Name = 'TestAlert'
            $script:mockNewAlert.Severity = 16
            $script:mockNewAlert.MessageID = 0

            # Mock the private functions
            Mock -CommandName 'Test-SqlDscIsAgentAlert' -MockWith { return $false }
        }

        Context 'When using basic parameters' {
            It 'Should create alert with severity successfully' {
                $null = New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16

                Should-Invoke -CommandName 'Test-SqlDscIsAgentAlert' -Exactly -Times 1 -Scope It
            }

            It 'Should create alert with message ID successfully' {
                $null = New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -MessageId 50001

                Should-Invoke -CommandName 'Test-SqlDscIsAgentAlert' -Exactly -Times 1 -Scope It
            }
        }

        Context 'When using PassThru parameter' {
            It 'Should return alert object for PassThru' {
                $result = New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -PassThru

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Agent.Alert])
                $result.Name | Should-Be 'TestAlert'
                $result.Severity | Should-Be 16
            }

            It 'Should not return alert object without PassThru' {
                $result = New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16

                $result | Should-BeFalsy
            }
        }

        BeforeDiscovery {
            $alertBoundaryValues = @(
                @{ PropertyName = 'Severity'; PropertyValue = 0 }
                @{ PropertyName = 'Severity'; PropertyValue = 25 }
                @{ PropertyName = 'MessageId'; PropertyValue = 0 }
                @{ PropertyName = 'MessageId'; PropertyValue = 2147483647 }
            )
        }

        Context 'When using boundary values' {
            It 'Should create one alert with <PropertyName> set to <PropertyValue>' -ForEach $alertBoundaryValues {
                $script:mockJobServer.MockAlertMethodCreateCalled = 0
                $alertProperties = @{ $PropertyName = $PropertyValue }

                $result = @($script:mockServerObject | New-SqlDscAgentAlert -Name 'Sales' @alertProperties -Force -PassThru)

                $result.Count | Should-Be 1
                $result[0].$PropertyName | Should-Be $PropertyValue
                $script:mockJobServer.MockAlertMethodCreateCalled | Should-Be 1
            }
        }

        Context 'When using pipeline input' {
            It 'Should create alert with severity using pipeline input' {
                $result = $script:mockServerObject | New-SqlDscAgentAlert -Name 'PipelineAlert1' -Severity 16

                $result | Should-BeFalsy
                Should-Invoke -CommandName 'Test-SqlDscIsAgentAlert' -Exactly -Times 1 -Scope It
            }

            It 'Should create alert with message ID using pipeline input' {
                $result = $script:mockServerObject | New-SqlDscAgentAlert -Name 'PipelineAlert2' -MessageId 50001

                $result | Should-BeFalsy
                Should-Invoke -CommandName 'Test-SqlDscIsAgentAlert' -Exactly -Times 1 -Scope It
            }

            It 'Should create alert with PassThru using pipeline input' {
                $result = $script:mockServerObject | New-SqlDscAgentAlert -Name 'PipelineAlert3' -Severity 16 -PassThru

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Agent.Alert])
                $result.Name | Should-Be 'PipelineAlert3'
                $result.Severity | Should-Be 16
            }

            It 'Should create alert with Force parameter using pipeline input to cover ConfirmPreference assignment' {
                $result = $script:mockServerObject | New-SqlDscAgentAlert -Name 'PipelineAlert4' -Severity 16 -Force

                $result | Should-BeFalsy
                Should-Invoke -CommandName 'Test-SqlDscIsAgentAlert' -Exactly -Times 1 -Scope It
            }

            It 'Should create alert with Force and PassThru using pipeline input' {
                $result = $script:mockServerObject | New-SqlDscAgentAlert -Name 'PipelineAlert5' -MessageId 60001 -Force -PassThru

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Agent.Alert])
                $result.Name | Should-Be 'PipelineAlert5'
                $result.MessageID | Should-Be 60001
            }
        }
    }

    Context 'When alert already exists' {
        BeforeAll {
            # Mock alert collection with existing alert
            $script:mockExistingAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockExistingAlert.Name = 'ExistingAlert'

            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockAlertCollection.Add($script:mockExistingAlert)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer

            Mock -CommandName 'Test-SqlDscIsAgentAlert' -MockWith { return $true }
        }

        It 'Should throw error' {
            $null = { New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'ExistingAlert' -Severity 16 } |
                Should-Throw -ExceptionMessage '*already exists*'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            # Mock alert collection (empty)
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer

            # Mock alert object
            $script:mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()

            Mock -CommandName 'Test-SqlDscIsAgentAlert' -MockWith { return $false }
        }

        It 'Should not create alert' {
            $null = New-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert' -Severity 16 -WhatIf
        }
    }
}
