[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Request-SqlDscRSDatabaseUpgradeScript' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Request-SqlDscRSDatabaseUpgradeScript').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When validating the Configuration parameter attributes' {
        BeforeAll {
            $commandMetadata = Get-Command -Name 'Request-SqlDscRSDatabaseUpgradeScript'
            $configurationParameter = $commandMetadata.Parameters['Configuration']
        }

        It 'Should have ValueFromPipeline set to True' {
            $configurationParameter.Attributes.ValueFromPipeline | Should-ContainCollection $true
        }

        It 'Should have Mandatory set to True' {
            $configurationParameter.Attributes.Mandatory | Should-ContainCollection $true
        }

        It 'Should have the expected parameter type' {
            $configurationParameter.ParameterType.Name | Should-Be 'Object'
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
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseUpgradeScript } | Should-Throw -FullyQualifiedErrorId 'RSRSDBUS0001,Request-SqlDscRSDatabaseUpgradeScript'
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
