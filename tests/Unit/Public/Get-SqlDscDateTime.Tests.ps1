[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDateTime' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscDateTime').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscDateTime'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-ServerObject] <Server> [[-DateTimeFunction] <string>] [[-StatementTimeout] <int>] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscDateTime'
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

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Get-SqlDscDateTime'
            MockParameterName  = 'DateTimeFunction'
            MockExpectedValues = @(
                'SYSDATETIME'
                'SYSDATETIMEOFFSET'
                'SYSUTCDATETIME'
                'GETDATE'
                'GETUTCDATE'
            )
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscDateTime').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.DateTime') -IgnoreOrder
    }

    Context 'When retrieving date and time from SQL Server' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'

            $mockDateTime = [System.DateTime]::Parse('2023-12-13 10:30:45.1234567')
        }

        Context 'When calling the command with only mandatory parameters' {
            BeforeAll {
                Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                    return $mockDateTime
                }
            }

            It 'Should execute the query using default SYSDATETIME function and return the DateTime result' {
                $result = Get-SqlDscDateTime -ServerObject $mockServerObject

                $result | Should-HaveType ([System.DateTime])
                $result | Should-Be $mockDateTime

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -ParameterFilter {
                    $Query -eq 'SELECT SYSDATETIME()'
                } -Scope It -Times 1
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            BeforeAll {
                Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                    return $mockDateTime
                }
            }

            It 'Should execute the query and return the DateTime result' {
                $result = $mockServerObject | Get-SqlDscDateTime

                $result | Should-HaveType ([System.DateTime])
                $result | Should-Be $mockDateTime

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -Scope It -Times 1
            }
        }

        Context 'When calling the command with DateTimeFunction parameter' {
            BeforeAll {
                Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                    return $mockDateTime
                }
            }

            It 'Should execute the query using <DateTimeFunction> function' -ForEach @(
                @{ DateTimeFunction = 'SYSDATETIME'; ExpectedQuery = 'SELECT SYSDATETIME()' }
                @{ DateTimeFunction = 'SYSDATETIMEOFFSET'; ExpectedQuery = 'SELECT SYSDATETIMEOFFSET()' }
                @{ DateTimeFunction = 'SYSUTCDATETIME'; ExpectedQuery = 'SELECT SYSUTCDATETIME()' }
                @{ DateTimeFunction = 'GETDATE'; ExpectedQuery = 'SELECT GETDATE()' }
                @{ DateTimeFunction = 'GETUTCDATE'; ExpectedQuery = 'SELECT GETUTCDATE()' }
            ) {
                $result = Get-SqlDscDateTime -ServerObject $mockServerObject -DateTimeFunction $DateTimeFunction

                $result | Should-HaveType ([System.DateTime])

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -ParameterFilter {
                    $Query -eq $ExpectedQuery
                } -Scope It -Times 1
            }
        }

        Context 'When calling the command with StatementTimeout parameter' {
            BeforeAll {
                Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                    return $mockDateTime
                }
            }

            It 'Should execute the query with the specified timeout' {
                $result = Get-SqlDscDateTime -ServerObject $mockServerObject -StatementTimeout 900

                $result | Should-HaveType ([System.DateTime])

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -ParameterFilter {
                    $StatementTimeout -eq 900
                } -Scope It -Times 1
            }
        }

        Context 'When the query returns a DateTimeOffset value' {
            BeforeAll {
                $mockDateTimeOffset = [System.DateTimeOffset]::Parse('2023-12-13 10:30:45.1234567 -05:00')

                Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                    return $mockDateTimeOffset
                }
            }

            It 'Should convert DateTimeOffset to DateTime and return the result' {
                $result = Get-SqlDscDateTime -ServerObject $mockServerObject -DateTimeFunction 'SYSDATETIMEOFFSET'

                $result | Should-HaveType ([System.DateTime])
                $result | Should-Be $mockDateTimeOffset.DateTime

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When an exception is thrown' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'

            Mock -CommandName Invoke-SqlDscScalarQuery -MockWith {
                throw 'Mocked error'
            }
        }

        Context 'When ErrorAction is set to Stop' {
            It 'Should throw the correct error' {
                $null = {
                    Get-SqlDscDateTime -ServerObject $mockServerObject -ErrorAction 'Stop'
                } | Should-Throw

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -Scope It -Times 1
            }
        }

        Context 'When ErrorAction is set to Ignore or SilentlyContinue' {
            It 'Should not throw an exception and does not return any result' {
                $result = Get-SqlDscDateTime -ServerObject $mockServerObject -ErrorAction 'Ignore'

                $result | Should-BeFalsy

                Should-Invoke -CommandName Invoke-SqlDscScalarQuery -Exactly -Scope It -Times 1
            }
        }
    }
}
