<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Test-AvailabilityReplicaSeedingModeAutomatic' -Tag 'TestAvailabilityReplicaSeedingModeAutomatic' {
    BeforeAll {
        $mockConnectSql = {
            $mock = @(
                (
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'Version' -Value $mockSqlVersion -PassThru
                )
            )

            # Type the mock as a server object
            $mock.PSObject.TypeNames.Insert(0, 'Microsoft.SqlServer.Management.Smo.Server')

            return $mock
        }

        $mockDynamic_SeedingMode = 'Manual'
        $mockInvokeQuery = {
            return @{
                Tables = @{
                    Rows = @{
                        seeding_mode_desc = $mockDynamic_SeedingMode
                    }
                }
            }
        }

        $testAvailabilityReplicaSeedingModeAutomaticParams = @{
            ServerName              = 'Server1'
            InstanceName            = 'MSSQLSERVER'
            AvailabilityGroupName   = 'Group1'
            AvailabilityReplicaName = 'Replica2'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-AvailabilityReplicaSeedingModeAutomatic').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-AvailabilityReplicaSeedingModeAutomatic'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerName] <string> [-InstanceName] <string> [-AvailabilityGroupName] <string> [-AvailabilityReplicaName] <string> [<CommonParameters>]'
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
    }

    Context 'When the replica seeding mode is manual' {
        BeforeEach {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSql
            Mock -CommandName Invoke-SqlDscQuery -MockWith $mockInvokeQuery
        }

        It 'Should return $false when the instance version is <_>' -ForEach @(11, 12) {
            $mockSqlVersion = $_

            Test-AvailabilityReplicaSeedingModeAutomatic @testAvailabilityReplicaSeedingModeAutomaticParams | Should-BeFalse

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 0
        }

        # Test SQL 2016 and later where Seeding Mode is supported.
        It 'Should return $false when the instance version is <_> and the replica seeding mode is manual' -ForEach @(13, 14, 15) {
            $mockSqlVersion = $_

            Test-AvailabilityReplicaSeedingModeAutomatic @testAvailabilityReplicaSeedingModeAutomaticParams | Should-BeFalse

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }
    }

    Context 'When the replica seeding mode is automatic' {
        BeforeEach {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSql
            Mock -CommandName Invoke-SqlDscQuery -MockWith $mockInvokeQuery
        }

        # Test SQL 2016 and later where Seeding Mode is supported.
        It 'Should return $true when the instance version is <_> and the replica seeding mode is automatic' -ForEach @(13, 14, 15) {
            $mockSqlVersion = $_
            $mockDynamic_SeedingMode = 'Automatic'

            Test-AvailabilityReplicaSeedingModeAutomatic @testAvailabilityReplicaSeedingModeAutomaticParams | Should-BeTrue

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }
    }
}
