[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-AgentAlertObject' -Tag 'Private' {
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
