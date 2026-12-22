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
