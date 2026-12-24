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
            [System.Object]::ReferenceEquals($result[1], $mockCaseInsensitiveAlert) | Should-BeTrue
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
        }

        It 'Should report the read failure and return only the alert from the next server' {
            $mockAvailableServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockAvailableServer.JobServer, 'TestAlert')
            $mockAvailableServer.JobServer.Alerts.Add($mockAlert)
            $mockServers = @($mockServer, $mockAvailableServer)

            $result = @($mockServers | Get-SqlDscAgentAlert -Name 'TestAlert' -ErrorAction 'Continue' 2>&1)

            $result.Count | Should-Be 2
            ($result[0] -is [System.Management.Automation.ErrorRecord]) | Should-BeTrue
            [System.Object]::ReferenceEquals($result[0].Exception.InnerException, $mockException) | Should-BeTrue
            [System.Object]::ReferenceEquals($result[1], $mockAlert) | Should-BeTrue
        }

        It 'Should expose the cause to a typed catch with ErrorAction Stop' {
            $caughtException = $null

            try
            {
                $null = Get-SqlDscAgentAlert -ServerObject $mockServer -Name 'TestAlert' -ErrorAction 'Stop'
            }
            catch [System.InvalidOperationException]
            {
                $caughtException = $_.Exception
            }

            [System.Object]::ReferenceEquals($caughtException.InnerException, $mockException) | Should-BeTrue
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
