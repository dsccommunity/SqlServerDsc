<#
    .SYNOPSIS
        Unit test for SqlReason class.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlReason' -Tag 'SqlReason' {
    Context 'When instantiating the class' {
        It 'Should not throw an error' {
            $script:mockSqlReasonInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                [SqlReason]::new()
            }
        }

        It 'Should be of the correct type' {
            $script:mockSqlReasonInstance | Should-BeTruthy
            $script:mockSqlReasonInstance.GetType().Name | Should-Be 'SqlReason'
        }
    }

    Context 'When setting an reading values' {
        It 'Should be able to set value in instance' {
            $script:mockSqlReasonInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $sqlReasonInstance = [SqlReason]::new()

                $sqlReasonInstance.Code = 'SqlAudit:SqlAudit:Ensure'
                $sqlReasonInstance.Phrase = 'The property Ensure should be "Present", but was "Absent"'

                return $sqlReasonInstance
            }
        }

        It 'Should be able read the values from instance' {
            $script:mockSqlReasonInstance.Code | Should-Be 'SqlAudit:SqlAudit:Ensure'
            $script:mockSqlReasonInstance.Phrase | Should-Be 'The property Ensure should be "Present", but was "Absent"'
        }
    }
}
