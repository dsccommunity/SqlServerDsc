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
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscAgentOperator').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscAgentOperator'
                MockParameterSetName   = 'All'
                MockExpectedParameters = '-ServerObject <Server> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscAgentOperator'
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
            (Get-Command -Name 'Get-SqlDscAgentOperator').DefaultParameterSet | Should-Be 'All'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscAgentOperator'
                MockParameterSetName           = 'All'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscAgentOperator'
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
                MockCommandName         = 'Get-SqlDscAgentOperator'
                MockParameterSetName    = 'All'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Operator[]')
            }
            @{
                MockCommandName         = 'Get-SqlDscAgentOperator'
                MockParameterSetName    = 'ByName'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Agent.Operator')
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
