[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-AgentOperatorObject' -Tag 'Private' {
    Context 'When refreshing the operators fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockOperators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
                Add-Member -InputObject $mockOperators -MemberType ScriptMethod -Name Refresh -Force -Value {
                    throw 'Lookup failed'
                }

                $mockServer | Add-Member -MemberType NoteProperty -Name JobServer -Force -Value @{
                    Operators = $mockOperators
                }

                Set-StrictMode -Version 1.0
                $null = { Get-AgentOperatorObject -ServerObject $mockServer -Name 'Operator' -Refresh } |
                    Should-Throw -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When operator exists' {
        BeforeAll {
            # Create a mock operator object
            $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
            $mockOperatorObject.Name = 'TestOperator'

            # Create a mock server object with a JobServer that contains operators
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockJobServer = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.JobServer'
            $mockOperators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $mockOperators.Add($mockOperatorObject)

            $mockJobServer | Add-Member -MemberType NoteProperty -Name 'Operators' -Value $mockOperators -Force
            $mockServerObject | Add-Member -MemberType NoteProperty -Name 'JobServer' -Value $mockJobServer -Force
        }

        It 'Should return the operator object when found' {
            InModuleScope -Parameters @{ mockServerObject = $mockServerObject } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-AgentOperatorObject -ServerObject $mockServerObject -Name 'TestOperator'
                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestOperator'
            }
        }
    }

    Context 'When operator does not exist' {
        BeforeAll {
            # Create a mock server object with an empty JobServer operators collection
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockJobServer = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.JobServer'
            $mockOperators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()

            $mockJobServer | Add-Member -MemberType NoteProperty -Name 'Operators' -Value $mockOperators -Force
            $mockServerObject | Add-Member -MemberType NoteProperty -Name 'JobServer' -Value $mockJobServer -Force
        }

        It 'Should return null when operator not found and ErrorAction is SilentlyContinue' {
            InModuleScope -Parameters @{ mockServerObject = $mockServerObject } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-AgentOperatorObject -ServerObject $mockServerObject -Name 'NonExistentOperator' -ErrorAction 'SilentlyContinue'
                $result | Should-BeFalsy
            }
        }

        It 'Should throw a terminating error when operator not found and ErrorAction is Stop' {
            InModuleScope -Parameters @{ mockServerObject = $mockServerObject } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = { Get-AgentOperatorObject -ServerObject $mockServerObject -Name 'NonExistentOperator' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage "*NonExistentOperator*not found*"
            }
        }
    }

    Context 'When using Refresh parameter' {
        BeforeAll {
            # Create a mock operator object
            $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
            $mockOperatorObject.Name = 'TestOperator'

            # Create a mock server object with a JobServer that contains operators
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockJobServer = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.JobServer'
            $mockOperators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $mockOperators.Add($mockOperatorObject)

            $mockJobServer | Add-Member -MemberType NoteProperty -Name 'Operators' -Value $mockOperators -Force
            $mockServerObject | Add-Member -MemberType NoteProperty -Name 'JobServer' -Value $mockJobServer -Force
        }

        It 'Should return the operator object when found' {
            InModuleScope -Parameters @{ mockServerObject = $mockServerObject } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-AgentOperatorObject -ServerObject $mockServerObject -Name 'TestOperator' -Refresh
                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestOperator'
            }
        }
    }
}
