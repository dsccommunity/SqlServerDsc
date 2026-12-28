[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscAgentAlert' -Tag 'Public' {
    Context 'When command has correct parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscAgentAlert').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscAgentAlert'
                MockParameterSetName   = 'All'
                MockExpectedParameters = '-ServerObject <Server> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscAgentAlert'
                MockParameterSetName   = 'ByName'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [<CommonParameters>]'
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

        It 'Should use All as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscAgentAlert').DefaultParameterSet | Should-Be 'All'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscAgentAlert'
                MockParameterSetName           = 'All'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscAgentAlert'
                MockParameterSetName           = 'ByName'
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

        It 'Should declare the expected output types for parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName         = 'Get-SqlDscAgentAlert'
                MockParameterSetName    = 'All'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Alert[]')
            }
            @{
                MockCommandName         = 'Get-SqlDscAgentAlert'
                MockParameterSetName    = 'ByName'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Alert')
            }
        ) {
            $mockOutputTypes = @(
                (Get-Command -Name $MockCommandName).ScriptBlock.Attributes |
                    Where-Object -FilterScript {
                        $_ -is [System.Management.Automation.OutputTypeAttribute] -and
                        $_.ParameterSetName -contains $MockParameterSetName
                    } |
                    ForEach-Object -Process { $_.Type.Name }
            )

            Should-BeCollection -Actual $mockOutputTypes -Expected $MockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When getting all alerts' {
        BeforeAll {
            # Mock alert objects using SMO stub types
            $script:mockAlert1 = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert1.Name = 'Alert1'
            $script:mockAlert1.Severity = 16

            $script:mockAlert2 = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert2.Name = 'Alert2'
            $script:mockAlert2.MessageID = 50001

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockAlertCollection.Add($script:mockAlert1)
            $script:mockAlertCollection.Add($script:mockAlert2)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should return all alerts when no name is specified' {
            $result = Get-SqlDscAgentAlert -ServerObject $script:mockServerObject

            $result | Should-BeCollection -Count 2
            $result[0].Name | Should-Be 'Alert1'
            $result[1].Name | Should-Be 'Alert2'
        }
    }

    Context 'When getting a specific alert' {
        BeforeAll {
            # Mock alert objects using SMO stub types
            $script:mockAlert1 = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
            $script:mockAlert1.Name = 'TestAlert'
            $script:mockAlert1.Severity = 16

            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
            $script:mockAlertCollection.Add($script:mockAlert1)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should return specific alert when name matches' {
            $result = Get-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'TestAlert'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestAlert'
            $result.Severity | Should-Be 16
        }

        It 'Should return null when alert does not exist' {
            $result = Get-SqlDscAgentAlert -ServerObject $script:mockServerObject -Name 'NonExistentAlert'

            $result | Should-BeFalsy
        }
    }

    Context 'When named alerts use different server collations' {
        It 'Should return the alert from the case-insensitive collection' {
            $mockCaseSensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockCaseInsensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockCaseInsensitiveServer.JobServer.Alerts =
                [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance([System.StringComparer]::OrdinalIgnoreCase)
            $mockCaseSensitiveAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockCaseSensitiveServer.JobServer, 'TestAlert')
            $mockCaseInsensitiveAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockCaseInsensitiveServer.JobServer, 'TestAlert')
            $mockCaseSensitiveServer.JobServer.Alerts.Add($mockCaseSensitiveAlert)
            $mockCaseInsensitiveServer.JobServer.Alerts.Add($mockCaseInsensitiveAlert)
            $mockServers = @($mockCaseSensitiveServer, $mockCaseInsensitiveServer)

            $result = @($mockServers | Get-SqlDscAgentAlert -Name 'testalert')

            $result.Count | Should-Be 2
            $result[0] | Should-BeNull
            $result[1] | Should-BeSame $mockCaseInsensitiveAlert
            $mockCaseSensitiveServer.JobServer.Alerts.MockNamedLookupCount | Should-Be 1
            $mockCaseInsensitiveServer.JobServer.Alerts.MockNamedLookupCount | Should-Be 1
        }
    }

    BeforeDiscovery {
        $readFailureCases = @(
            @{
                Member       = 'JobServer getter'
                SetException = { $mockServer.MockJobServerException = $mockException }
            }
            @{
                Member       = 'Alerts getter'
                SetException = { $mockServer.JobServer.MockAlertsException = $mockException }
            }
            @{
                Member       = 'named Alerts indexer'
                SetException = { $mockServer.JobServer.Alerts.MockNamedLookupException = $mockException }
            }
        )
    }

    Context 'When the <Member> fails during a named lookup' -ForEach $readFailureCases {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockException = [System.InvalidOperationException]::new("$Member read failed")
            . $SetException

            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockFirstAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockFirstServer.JobServer, 'TestAlert')
            $mockThirdAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockThirdServer.JobServer, 'TestAlert')
            $mockFirstServer.JobServer.Alerts.Add($mockFirstAlert)
            $mockThirdServer.JobServer.Alerts.Add($mockThirdAlert)
            $mockServers = @($mockFirstServer, $mockServer, $mockThirdServer)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Get-SqlDscAgentAlert -Name 'TestAlert' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstAlert
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.InnerException | Should-BeSame $mockException
            $mockResult[2] | Should-BeSame $mockThirdAlert
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Get-SqlDscAgentAlert -Name 'TestAlert' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.InnerException | Should-BeSame $mockException
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstAlert
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            # Mock alert collection
            $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Alerts = $script:mockAlertCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should accept server object from pipeline' {
            $result = $script:mockServerObject | Get-SqlDscAgentAlert
            $result | Should-BeFalsy
        }
    }
}
