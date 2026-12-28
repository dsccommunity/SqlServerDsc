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

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-ServiceAccount').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-ServiceAccount'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServiceAccount] <pscredential> [<CommonParameters>]'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-ServiceAccount').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
        }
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
