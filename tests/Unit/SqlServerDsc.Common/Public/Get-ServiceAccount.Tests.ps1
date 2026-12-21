<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Get-ServiceAccount' -Tag 'GetServiceAccount' {
    BeforeAll {
        $mockLocalSystemAccountUserName = 'NT AUTHORITY\SYSTEM'
        $mockLocalSystemAccountCredential = New-Object System.Management.Automation.PSCredential $mockLocalSystemAccountUserName, (ConvertTo-SecureString 'Password1' -AsPlainText -Force)

        $mockManagedServiceAccountUserName = 'CONTOSO\msa$'
        $mockManagedServiceAccountCredential = New-Object System.Management.Automation.PSCredential $mockManagedServiceAccountUserName, (ConvertTo-SecureString 'Password1' -AsPlainText -Force)

        $mockDomainAccountUserName = 'CONTOSO\User1'
        $mockDomainAccountCredential = New-Object System.Management.Automation.PSCredential $mockDomainAccountUserName, (ConvertTo-SecureString 'Password1' -AsPlainText -Force)

        $mockLocalServiceAccountUserName = 'NT SERVICE\MyService'
        $mockLocalServiceAccountCredential = New-Object System.Management.Automation.PSCredential $mockLocalServiceAccountUserName, (ConvertTo-SecureString 'Password1' -AsPlainText -Force)
    }

    Context 'When getting service account' {
        It 'Should return NT AUTHORITY\SYSTEM' {
            $returnValue = Get-ServiceAccount -ServiceAccount $mockLocalSystemAccountCredential

            $returnValue.UserName | Should-Be $mockLocalSystemAccountUserName
            $returnValue.Password | Should-BeFalsy
        }

        It 'Should return Domain Account and Password' {
            $returnValue = Get-ServiceAccount -ServiceAccount $mockDomainAccountCredential

            $returnValue.UserName | Should-Be $mockDomainAccountUserName
            $returnValue.Password | Should-Be $mockDomainAccountCredential.GetNetworkCredential().Password
        }

        It 'Should return managed service account' {
            $returnValue = Get-ServiceAccount -ServiceAccount $mockManagedServiceAccountCredential

            $returnValue.UserName | Should-Be $mockManagedServiceAccountUserName
        }

        It 'Should return local service account' {
            $returnValue = Get-ServiceAccount -ServiceAccount $mockLocalServiceAccountCredential

            $returnValue.UserName | Should-Be $mockLocalServiceAccountUserName
            $returnValue.Password | Should-BeFalsy
        }
    }
}
