[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-AgentAlertObject' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-AgentAlertObject').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-AgentAlertObject').OutputType.Name)
                $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Alert')

                Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
            }
        }
    }

    Context 'When getting an alert object' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                # Mock the alert object using SMO stub types
                $script:mockAlertObject = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::CreateTypeInstance()
                $script:mockAlertObject.Name = 'TestAlert'
                $script:mockAlertObject.Severity = 16
                $script:mockAlertObject.MessageID = 0

                # Mock alert collection
                $script:mockAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()
                $script:mockAlertCollection.Add($script:mockAlertObject)

                # Mock JobServer object
                $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
                $script:mockJobServer.Alerts = $script:mockAlertCollection

                # Mock the server object
                $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $script:mockServerObject.JobServer = $script:mockJobServer
            }
        }

        It 'Should return the correct alert object when alert exists' {
            InModuleScope -ScriptBlock {
                $result = Get-AgentAlertObject -ServerObject $script:mockServerObject -Name 'TestAlert'

                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestAlert'
                $result.Severity | Should-Be '16'
            }
        }

        It 'Should return null when alert does not exist' {
            InModuleScope -ScriptBlock {
                $result = Get-AgentAlertObject -ServerObject $script:mockServerObject -Name 'NonExistentAlert'

                $result | Should-BeFalsy
            }
        }
    }

    Context 'When the alert collection is case-sensitive' {
        It 'Should return null if the case does not match' {
            InModuleScope -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockServer.JobServer, 'MyAlert')
                $mockServer.JobServer.Alerts.Add($mockAlert)

                Set-StrictMode -Version 1.0
                $result = Get-AgentAlertObject -ServerObject $mockServer -Name 'myalert'

                $result | Should-BeNull
            }
        }

        It 'Should return only the requested alert if two names differ only in case' {
            InModuleScope -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockServer.JobServer, 'MyAlert')
                $mockMatch = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockServer.JobServer, 'myalert')
                $mockServer.JobServer.Alerts.Add($mockAlert)
                $mockServer.JobServer.Alerts.Add($mockMatch)

                Set-StrictMode -Version 1.0
                $result = Get-AgentAlertObject -ServerObject $mockServer -Name 'myalert'

                $result | Should-BeSame $mockMatch
            }
        }
    }

    Context 'When server object has no alerts' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                # Mock alert collection (empty)
                $script:mockEmptyAlertCollection = [Microsoft.SqlServer.Management.Smo.Agent.AlertCollection]::CreateTypeInstance()

                # Mock JobServer object
                $script:mockEmptyJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
                $script:mockEmptyJobServer.Alerts = $script:mockEmptyAlertCollection

                # Mock server object with empty alerts collection
                $script:mockEmptyServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $script:mockEmptyServerObject.JobServer = $script:mockEmptyJobServer
            }
        }

        It 'Should return null when no alerts exist' {
            InModuleScope -ScriptBlock {
                $result = Get-AgentAlertObject -ServerObject $script:mockEmptyServerObject -Name 'TestAlert'

                $result | Should-BeFalsy
            }
        }
    }
}
