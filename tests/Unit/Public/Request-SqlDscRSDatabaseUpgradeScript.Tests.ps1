[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Request-SqlDscRSDatabaseUpgradeScript' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Request-SqlDscRSDatabaseUpgradeScript').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Request-SqlDscRSDatabaseUpgradeScript'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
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
                MockCommandName                = 'Request-SqlDscRSDatabaseUpgradeScript'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Request-SqlDscRSDatabaseUpgradeScript').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When generating database upgrade script successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                DatabaseName = 'ReportServer'
                Version      = '15.0.2000.5'
            }

            $mockScript = @"
-- Upgrade script for ReportServer database
ALTER TABLE dbo.Catalog ADD NewColumn nvarchar(100) NULL;
GO
"@

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Script = $mockScript
                }
            }
        }

        It 'Should return the database upgrade script' {
            $result = $mockCimInstance | Request-SqlDscRSDatabaseUpgradeScript

            $result | Should-BeTruthy
            $result | Should-BeLikeString '*Upgrade script*'
            $result | Should-BeLikeString '*ALTER TABLE*'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseUpgradeScript' -and
                $Arguments.DatabaseName -eq 'ReportServer' -and
                $Arguments.ServerVersion -eq '15.0.2000.5'
            } -Times 1
        }
    }

    Context 'When no upgrade is needed' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                DatabaseName = 'ReportServer'
                Version      = '15.0.2000.5'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Script = ''
                }
            }
        }

        It 'Should return an empty script' {
            $result = $mockCimInstance | Request-SqlDscRSDatabaseUpgradeScript

            $result | Should-BeFalsy

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                DatabaseName = 'ReportServer'
                Version      = '15.0.2000.5'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method GenerateDatabaseUpgradeScript() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseUpgradeScript } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'RSRSDBUS0001,Request-SqlDscRSDatabaseUpgradeScript'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                DatabaseName = 'ReportServer'
                Version      = '15.0.2000.5'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Script = '-- Upgrade script'
                }
            }
        }

        It 'Should generate database upgrade script' {
            $result = Request-SqlDscRSDatabaseUpgradeScript -Configuration $mockCimInstance

            $result | Should-BeTruthy

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
