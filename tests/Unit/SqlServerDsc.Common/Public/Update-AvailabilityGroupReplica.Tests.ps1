<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Update-AvailabilityGroupReplica' -Tag 'UpdateAvailabilityGroupReplica' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Update-AvailabilityGroupReplica').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Update-AvailabilityGroupReplica'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-AvailabilityGroupReplica] <AvailabilityReplica> [<CommonParameters>]'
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

    Context 'When the Availability Group Replica is altered' {
        It 'Should silently alter the Availability Group Replica' {
            $availabilityReplica = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica

            $null = Update-AvailabilityGroupReplica -AvailabilityGroupReplica $availabilityReplica
        }

        It 'Should throw the correct error, AlterAvailabilityGroupReplicaFailed, when altering the Availability Group Replica fails' {
            $availabilityReplica = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $availabilityReplica.Name = 'AlterFailed'

            $mockLocalizedString = InModuleScope -ScriptBlock {
                $script:localizedData.AlterAvailabilityGroupReplicaFailed
            }

            $mockErrorRecord = Get-InvalidOperationRecord -Message (
                $mockLocalizedString -f $availabilityReplica.Name
            )

            $mockErrorRecord.Exception.Message | Should-BeTruthy

            $null = { Update-AvailabilityGroupReplica -AvailabilityGroupReplica $availabilityReplica } |
                Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
        }
    }
}
