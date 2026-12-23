[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Invoke-SqlDscScalarQuery' -Tag 'Public' {
    Context 'When redacting the query fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName ConvertTo-RedactedText -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Invoke-SqlDscScalarQuery -ServerObject $mockServer -Query 'SELECT 1' -RedactText '1' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-ServerObject] <Server> [-Query] <string> [[-StatementTimeout] <int>] [[-RedactText] <string[]>] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Invoke-SqlDscScalarQuery').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name       = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name       = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have ServerObject as a mandatory parameter' {
        $parameterInfo = (Get-Command -Name 'Invoke-SqlDscScalarQuery').Parameters['ServerObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have Query as a mandatory parameter' {
        $parameterInfo = (Get-Command -Name 'Invoke-SqlDscScalarQuery').Parameters['Query']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should accept ServerObject from pipeline' {
        $parameterInfo = (Get-Command -Name 'Invoke-SqlDscScalarQuery').Parameters['ServerObject']
        $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    Context 'When executing a scalar query' {
        BeforeAll {
            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection'
            $mockConnectionContext.StatementTimeout = 100
            $mockConnectionContext | Add-Member -MemberType 'ScriptMethod' -Name 'ExecuteScalar' -Value {
                param
                (
                    [Parameter()]
                    [System.String]
                    $sqlCommand
                )

                $script:mockMethodExecuteScalarCallCount += 1

                return $script:mockExecuteScalarResult
            } -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'NoteProperty' -Name 'ConnectionContext' -Value $mockConnectionContext -PassThru -Force
        }

        BeforeEach {
            $script:mockMethodExecuteScalarCallCount = 0
            $script:mockExecuteScalarResult = $null
        }

        Context 'When calling the command with only mandatory parameters' {
            It 'Should execute the query without throwing and return the scalar result' {
                $script:mockExecuteScalarResult = 'TestResult'

                $result = Invoke-SqlDscScalarQuery -ServerObject $mockServerObject -Query 'SELECT @@VERSION'

                $result | Should-Be 'TestResult'

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should execute the query without throwing and return the scalar result' {
                $script:mockExecuteScalarResult = '12345'

                $result = $mockServerObject | Invoke-SqlDscScalarQuery -Query 'SELECT 12345'

                $result | Should-Be '12345'

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When calling the command with optional parameter StatementTimeout' {
            It 'Should execute the query without throwing and return the scalar result' {
                $script:mockExecuteScalarResult = 42

                $result = Invoke-SqlDscScalarQuery -StatementTimeout 900 -ServerObject $mockServerObject -Query 'SELECT 42'

                $result | Should-Be 42

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When calling the command with optional parameter RedactText' {
            It 'Should execute the query without throwing and return the scalar result' {
                $script:mockExecuteScalarResult = 'Success'

                $result = Invoke-SqlDscScalarQuery -RedactText @('MySecret') -ServerObject $mockServerObject -Query 'SELECT MySecret'

                $result | Should-Be 'Success'

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When the query returns a DateTime value' {
            It 'Should return the DateTime value' {
                $script:mockExecuteScalarResult = [System.DateTime]::Parse('2023-01-01 12:00:00')

                $result = Invoke-SqlDscScalarQuery -ServerObject $mockServerObject -Query 'SELECT SYSDATETIME()'

                $result | Should-HaveType ([System.DateTime])
                $result | Should-Be ([System.DateTime]::Parse('2023-01-01 12:00:00'))

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When the query returns null' {
            It 'Should return null' {
                $script:mockExecuteScalarResult = $null

                $result = Invoke-SqlDscScalarQuery -ServerObject $mockServerObject -Query 'SELECT NULL'

                $result | Should-BeFalsy

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }
    }

    Context 'When an exception is thrown' {
        BeforeAll {
            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection'
            $mockConnectionContext.StatementTimeout = 100
            $mockConnectionContext | Add-Member -MemberType 'ScriptMethod' -Name 'ExecuteScalar' -Value {
                $script:mockMethodExecuteScalarCallCount += 1

                throw 'Mocked error'
            } -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'NoteProperty' -Name 'ConnectionContext' -Value $mockConnectionContext -PassThru -Force
        }

        BeforeEach {
            $script:mockMethodExecuteScalarCallCount = 0
        }

        Context 'When ErrorAction is set to Stop' {
            It 'Should throw the correct error' {
                $null = {
                    Invoke-SqlDscScalarQuery -ServerObject $mockServerObject -Query 'SELECT invalid' -ErrorAction 'Stop'
                } | Should-Throw -ExceptionMessage '*Mocked error*'

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }

        Context 'When ErrorAction is set to Ignore' {
            It 'Should not throw an exception and does not return any result' {
                $result = Invoke-SqlDscScalarQuery -ServerObject $mockServerObject -Query 'SELECT invalid' -ErrorAction 'Ignore'

                $result | Should-BeFalsy

                $mockMethodExecuteScalarCallCount | Should-Be 1
            }
        }
    }
}
