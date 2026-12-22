<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Find-ExceptionByNumber' -Tag 'FindExceptionByNumber' {
    BeforeAll {
        $mockInnerException = New-Object System.Exception 'This is a mock inner exception object'
        $mockInnerException | Add-Member -Name 'Number' -Value 2 -MemberType NoteProperty

        $mockException = New-Object System.Exception 'This is a mock exception object', $mockInnerException
        $mockException | Add-Member -Name 'Number' -Value 1 -MemberType NoteProperty
    }

    Context 'When searching Exception objects' {
        It 'Should return true for main exception' {
            Find-ExceptionByNumber -ExceptionToSearch $mockException -ErrorNumber 1 | Should-BeTrue
        }

        It 'Should return true for inner exception' {
            Find-ExceptionByNumber -ExceptionToSearch $mockException -ErrorNumber 2 | Should-BeTrue
        }

        It 'Should return false when message not found' {
            Find-ExceptionByNumber -ExceptionToSearch $mockException -ErrorNumber 3 | Should-BeFalse
        }
    }
}
