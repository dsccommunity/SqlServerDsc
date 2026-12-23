[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscAgentOperator' -Tag 'Public' {
    Context 'When Get-AgentOperatorObject fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the lookup failure and skip later inputs' {
            $null = {
                @($mockServer, $mockServer) | Get-SqlDscAgentOperator -Name 'Sales' -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 1 -Scope It
        }
    }

    Context 'When command has correct parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'All'
                ExpectedParameters = '-ServerObject <Server> [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'ByName'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscAgentOperator').ParameterSets |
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
        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscAgentOperator').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter in ByName parameter set' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscAgentOperator').Parameters['Name']
            $byNameParameterSet = $parameterInfo.ParameterSets['ByName']
            $byNameParameterSet.IsMandatory | Should-BeTrue
        }
    }

    Context 'When getting all operators' {
        BeforeAll {
            # Mock operator objects using SMO stub types
            $script:mockOperator1 = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator1.Name = 'Operator1'
            $script:mockOperator1.EmailAddress = 'operator1@contoso.com'

            $script:mockOperator2 = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator2.Name = 'Operator2'
            $script:mockOperator2.EmailAddress = 'operator2@contoso.com'

            # Mock operator collection
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $script:mockOperatorCollection.Add($script:mockOperator1)
            $script:mockOperatorCollection.Add($script:mockOperator2)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should return all operators when no name is specified' {
            $result = Get-SqlDscAgentOperator -ServerObject $script:mockServerObject

            $result | Should-BeCollection -Count 2
            $result[0].Name | Should-Be 'Operator1'
            $result[1].Name | Should-Be 'Operator2'
        }
    }

    Context 'When getting a specific operator' {
        BeforeAll {
            # Mock operator objects using SMO stub types
            $script:mockOperator1 = [Microsoft.SqlServer.Management.Smo.Agent.Operator]::CreateTypeInstance()
            $script:mockOperator1.Name = 'TestOperator'
            $script:mockOperator1.EmailAddress = 'test@contoso.com'

            # Mock operator collection
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()
            $script:mockOperatorCollection.Add($script:mockOperator1)

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should return specific operator when name matches' {
            $result = Get-SqlDscAgentOperator -ServerObject $script:mockServerObject -Name 'TestOperator'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestOperator'
            $result.EmailAddress | Should-Be 'test@contoso.com'
        }

        Context 'When the named operator is missing' {
            BeforeDiscovery {
                $missingOperatorCases = @(
                    @{
                        Caller          = 'default'
                        ErrorParameters = @{}
                    }
                    @{
                        Caller          = 'silent'
                        ErrorParameters = @{ ErrorAction = 'SilentlyContinue' }
                    }
                    @{
                        Caller          = 'guarded'
                        ErrorParameters = @{ ErrorAction = 'Stop' }
                    }
                )
            }

            BeforeAll {
                $mockMissingOperatorParameters = @{
                    ServerObject = $script:mockServerObject
                    Name         = 'NonExistentOperator'
                }
            }

            It 'Should emit zero objects or errors for a <Caller> caller' -ForEach $missingOperatorCases {
                $result = @(Get-SqlDscAgentOperator @mockMissingOperatorParameters @ErrorParameters 2>&1)

                $result.Count | Should-Be 0
            }
        }

        Context 'When the pipeline contains a missing operator followed by an existing operator' {
            BeforeAll {
                $mockEmptyJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
                $mockEmptyJobServer.Operators = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()

                $mockEmptyServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockEmptyServer.JobServer = $mockEmptyJobServer
            }

            It 'Should send only the existing operator to the downstream command' {
                $result = @(
                    @($mockEmptyServer, $script:mockServerObject) |
                        Get-SqlDscAgentOperator -Name 'TestOperator' |
                        ForEach-Object -Process { [PSCustomObject] @{ InputObject = $_ } }
                )

                $result.Count | Should-Be 1
                $result[0].InputObject | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                $result[0].InputObject.Name | Should-Be 'TestOperator'
            }
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            # Mock operator collection
            $script:mockOperatorCollection = [Microsoft.SqlServer.Management.Smo.Agent.OperatorCollection]::CreateTypeInstance()

            # Mock JobServer object
            $script:mockJobServer = [Microsoft.SqlServer.Management.Smo.Agent.JobServer]::CreateTypeInstance()
            $script:mockJobServer.Operators = $script:mockOperatorCollection

            # Mock server object
            $script:mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $script:mockServerObject.JobServer = $script:mockJobServer
        }

        It 'Should emit zero objects from an empty collection over the pipeline' {
            $result = @($script:mockServerObject | Get-SqlDscAgentOperator)

            $result.Count | Should-Be 0
        }
    }
}
