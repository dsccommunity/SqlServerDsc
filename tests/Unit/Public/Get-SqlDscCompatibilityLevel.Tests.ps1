[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscCompatibilityLevel' -Tag 'Public' {
    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscCompatibilityLevel').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscCompatibilityLevel'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscCompatibilityLevel'
                MockParameterSetName   = 'Version'
                MockExpectedParameters = '-Version <Version> [<CommonParameters>]'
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

        It 'Should use ServerObject as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscCompatibilityLevel').DefaultParameterSet | Should-Be 'ServerObject'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscCompatibilityLevel'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscCompatibilityLevel'
                MockParameterSetName           = 'Version'
                MockExpectedPipelineParameters = @()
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscCompatibilityLevel').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String[]') -IgnoreOrder
        }
    }

    Context 'When getting compatibility levels for a server object' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MSSQLSERVER'
        }

        Context 'When SQL Server version is 16 (SQL Server 2022)' {
            BeforeAll {
                $mockServerObject.VersionMajor = 16
            }

            It 'Should return all supported compatibility levels from 100 to 160' {
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-ContainCollection 'Version120'
                $result | Should-ContainCollection 'Version130'
                $result | Should-ContainCollection 'Version140'
                $result | Should-ContainCollection 'Version150'
                $result | Should-ContainCollection 'Version160'
                $result | Should-NotContainCollection 'Version90'
                $result | Should-NotContainCollection 'Version80'
            }
        }

        Context 'When SQL Server version is 17 (SQL Server 2025)' {
            BeforeAll {
                $mockServerObject.VersionMajor = 17
            }

            It 'Should return all supported compatibility levels from 100 to 170' {
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-ContainCollection 'Version120'
                $result | Should-ContainCollection 'Version130'
                $result | Should-ContainCollection 'Version140'
                $result | Should-ContainCollection 'Version150'
                $result | Should-ContainCollection 'Version160'
                $result | Should-ContainCollection 'Version170'
                $result | Should-NotContainCollection 'Version90'
                $result | Should-NotContainCollection 'Version80'
            }
        }

        Context 'When SQL Server version is 15 (SQL Server 2019)' {
            BeforeAll {
                $mockServerObject.VersionMajor = 15
            }

            It 'Should return all supported compatibility levels from 100 to 150' {
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-ContainCollection 'Version120'
                $result | Should-ContainCollection 'Version130'
                $result | Should-ContainCollection 'Version140'
                $result | Should-ContainCollection 'Version150'
                $result | Should-NotContainCollection 'Version160'
                $result | Should-NotContainCollection 'Version90'
            }
        }

        Context 'When SQL Server version is 11 (SQL Server 2012)' {
            BeforeAll {
                $mockServerObject.VersionMajor = 11
            }

            It 'Should return all supported compatibility levels from 90 to 110' {
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject

                $result | Should-ContainCollection 'Version90'
                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-NotContainCollection 'Version120'
                $result | Should-NotContainCollection 'Version80'
            }
        }

        Context 'When SQL Server version is 10 (SQL Server 2008/2008 R2)' {
            BeforeAll {
                $mockServerObject.VersionMajor = 10
            }

            It 'Should return all supported compatibility levels from 80 to 100' {
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject

                $result | Should-ContainCollection 'Version80'
                $result | Should-ContainCollection 'Version90'
                $result | Should-ContainCollection 'Version100'
                $result | Should-NotContainCollection 'Version110'
            }
        }

        Context 'When SQL Server version is newer than SMO library supports' {
            BeforeAll {
                # Assuming SMO library supports up to Version170
                $mockServerObject.VersionMajor = 18
            }

            It 'Should return available compatibility levels and output a warning' {
                # Suppress warning output for cleaner test results
                $result = Get-SqlDscCompatibilityLevel -ServerObject $mockServerObject 3>&1

                # Should contain warnings
                $warnings = $result | Where-Object -FilterScript { $_ -is [System.Management.Automation.WarningRecord] }
                $warnings | Should-BeTruthy
                $warnings[0].Message | Should-MatchString 'SMO library does not support SQL Server major version 18'

                # Should still return compatibility levels up to what SMO knows
                $compatLevels = $result | Where-Object -FilterScript { $_ -is [System.String] }
                $compatLevels | Should-ContainCollection 'Version100'
            }
        }
    }

    Context 'When getting compatibility levels using Version parameter' {
        Context 'When version is 16.0.1000.6 (SQL Server 2022)' {
            It 'Should return all supported compatibility levels from 100 to 160' {
                $result = Get-SqlDscCompatibilityLevel -Version '16.0.1000.6'

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-ContainCollection 'Version120'
                $result | Should-ContainCollection 'Version130'
                $result | Should-ContainCollection 'Version140'
                $result | Should-ContainCollection 'Version150'
                $result | Should-ContainCollection 'Version160'
                $result | Should-NotContainCollection 'Version90'
            }
        }

        Context 'When version is 17.0.1000.0 (SQL Server 2025)' {
            It 'Should return all supported compatibility levels from 100 to 170' {
                $result = Get-SqlDscCompatibilityLevel -Version '17.0.1000.0'

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-ContainCollection 'Version120'
                $result | Should-ContainCollection 'Version130'
                $result | Should-ContainCollection 'Version140'
                $result | Should-ContainCollection 'Version150'
                $result | Should-ContainCollection 'Version160'
                $result | Should-ContainCollection 'Version170'
                $result | Should-NotContainCollection 'Version90'
            }
        }

        Context 'When version is 15.0.2000.5 (SQL Server 2019)' {
            It 'Should return all supported compatibility levels from 100 to 150' {
                $result = Get-SqlDscCompatibilityLevel -Version '15.0.2000.5'

                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version150'
                $result | Should-NotContainCollection 'Version160'
            }
        }

        Context 'When version is 11.0.2100.60 (SQL Server 2012)' {
            It 'Should return all supported compatibility levels from 90 to 110' {
                $result = Get-SqlDscCompatibilityLevel -Version '11.0.2100.60'

                $result | Should-ContainCollection 'Version90'
                $result | Should-ContainCollection 'Version100'
                $result | Should-ContainCollection 'Version110'
                $result | Should-NotContainCollection 'Version120'
                $result | Should-NotContainCollection 'Version80'
            }
        }

        Context 'When version is 10.50.1600.1 (SQL Server 2008 R2)' {
            It 'Should return all supported compatibility levels from 80 to 100' {
                $result = Get-SqlDscCompatibilityLevel -Version '10.50.1600.1'

                $result | Should-ContainCollection 'Version80'
                $result | Should-ContainCollection 'Version90'
                $result | Should-ContainCollection 'Version100'
                $result | Should-NotContainCollection 'Version110'
            }
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MSSQLSERVER'
            $mockServerObject.VersionMajor = 16
        }

        It 'Should accept ServerObject from pipeline' {
            $result = $mockServerObject | Get-SqlDscCompatibilityLevel

            $result | Should-ContainCollection 'Version160'
            $result | Should-ContainCollection 'Version100'
        }
    }
}
