[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-SqlDscAgentOperator' -Tag 'Public' {
    BeforeAll {
        $mockOperatorName = 'TestOperator'
        $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Assert-SqlDscAgentOperator').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Assert-SqlDscAgentOperator'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [<CommonParameters>]'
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
            MockCommandName                = 'Assert-SqlDscAgentOperator'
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

    Context 'When operator exists' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                return $mockOperatorObject
            }
        }

        It 'Should not throw and not return anything when operator found' {
            $null = Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name $mockOperatorName
        }

        It 'Should call Get-AgentOperatorObject with correct parameters' {
            Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name $mockOperatorName

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and
                $Name -eq $mockOperatorName -and
                $ErrorAction -eq 'Stop'
            } -Times 1
        }
    }

    Context 'When operator does not exist' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $errorMessage = "The operator 'NonExistentOperator' does not exist on the instance 'TestInstance'."
                $exception = [System.InvalidOperationException]::new($errorMessage)
                $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                    $exception,
                    'GAOO0001',
                    [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                    'NonExistentOperator'
                )
                throw $errorRecord
            }
        }

        It 'Should throw a terminating error when operator not found' {
            $null = { Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name 'NonExistentOperator' } | Should-Throw -ExceptionMessage "*NonExistentOperator*does not exist*"
        }

        It 'Should call Get-AgentOperatorObject once before throwing error' {
            try
            {
                Assert-SqlDscAgentOperator -ServerObject $mockServerObject -Name 'NonExistentOperator'
            }
            catch
            {
                # Expected to throw
            }

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -Times 1
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            Mock -CommandName Get-AgentOperatorObject -MockWith {
                $mockOperatorObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                return $mockOperatorObject
            }
        }

        It 'Should accept ServerObject from pipeline' {
            $null = $mockServerObject | Assert-SqlDscAgentOperator -Name $mockOperatorName
        }

        It 'Should call Get-AgentOperatorObject with correct parameters when using pipeline' {
            $mockServerObject | Assert-SqlDscAgentOperator -Name $mockOperatorName

            Should-Invoke -CommandName Get-AgentOperatorObject -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and
                $Name -eq $mockOperatorName -and
                $ErrorAction -eq 'Stop'
            } -Times 1
        }
    }
}
