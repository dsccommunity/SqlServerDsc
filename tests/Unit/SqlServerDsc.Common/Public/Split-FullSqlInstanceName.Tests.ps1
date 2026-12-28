<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Split-FullSqlInstanceName' -Tag 'SplitFullSqlInstanceName' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Split-FullSqlInstanceName').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Split-FullSqlInstanceName'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-FullSqlInstanceName] <string> [<CommonParameters>]'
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

    Context 'When the "FullSqlInstanceName" parameter is not supplied' {
        It 'Should throw when the "FullSqlInstanceName" parameter is $null' {
            $null = { Split-FullSqlInstanceName -FullSqlInstanceName $null } | Should-Throw
        }

        It 'Should throw when the "FullSqlInstanceName" parameter is an empty string' {
            $null = { Split-FullSqlInstanceName -FullSqlInstanceName '' } | Should-Throw
        }
    }

    Context 'When the "FullSqlInstanceName" parameter is supplied' {
        It 'Should throw when the "FullSqlInstanceName" parameter is "ServerName"' {
            $result = Split-FullSqlInstanceName -FullSqlInstanceName 'ServerName'

            $result.Count | Should-Be 2
            $result.ServerName | Should-Be 'ServerName'
            $result.InstanceName | Should-Be 'MSSQLSERVER'
        }

        It 'Should throw when the "FullSqlInstanceName" parameter is "ServerName\InstanceName"' {
            $result = Split-FullSqlInstanceName -FullSqlInstanceName 'ServerName\InstanceName'

            $result.Count | Should-Be 2
            $result.ServerName | Should-Be 'ServerName'
            $result.InstanceName | Should-Be 'InstanceName'
        }
    }
}
