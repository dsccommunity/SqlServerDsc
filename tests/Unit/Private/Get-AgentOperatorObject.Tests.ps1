[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-AgentOperatorObject' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-AgentOperatorObject').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-AgentOperatorObject').OutputType.Name)
                $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Operator')

                Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
            }
        }
    }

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
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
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

            $mockLookupParameters = @{
                ServerObject = $mockServerObject
                Name         = 'NonExistentOperator'
            }
        }

        It 'Should emit zero objects and report the missing operator with ErrorAction SilentlyContinue' {
            InModuleScope -Parameters @{ mockLookupParameters = $mockLookupParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = @(
                    Get-AgentOperatorObject @mockLookupParameters -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors
                )

                $result.Count | Should-Be 0
                $lookupErrors.Count | Should-Be 1
                $lookupErrors[0].FullyQualifiedErrorId | Should-Be 'GAOO0001,Get-AgentOperatorObject'
                $lookupErrors[0].CategoryInfo.Category | Should-Be 'ObjectNotFound'
                $lookupErrors[0].TargetObject | Should-Be 'NonExistentOperator'
            }
        }

        It 'Should throw the missing operator error with ErrorAction Stop' {
            InModuleScope -Parameters @{ mockLookupParameters = $mockLookupParameters } -ScriptBlock {
                $mockErrorMessage = $script:localizedData.AgentOperator_NotFound -f 'NonExistentOperator'

                Set-StrictMode -Version 1.0

                $caughtError = { Get-AgentOperatorObject @mockLookupParameters -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage $mockErrorMessage

                $caughtError.FullyQualifiedErrorId | Should-Be 'GAOO0001,Get-AgentOperatorObject'
                $caughtError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
                $caughtError.TargetObject | Should-Be 'NonExistentOperator'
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
