<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Test-ImpersonatePermissions' -Tag 'TestImpersonatePermissions' {
    BeforeAll {
        $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter = {
            $Permissions -eq @('IMPERSONATE ANY LOGIN')
        }

        $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter = {
            $Permissions -eq @('CONTROL SERVER')
        }

        $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter = {
            $Permissions -eq @('IMPERSONATE')
        }

        $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter = {
            $Permissions -eq @('CONTROL')
        }

        $mockConnectionContextObject = New-Object -TypeName Microsoft.SqlServer.Management.Common.ServerConnection
        $mockConnectionContextObject.TrueLogin = 'Login1'

        $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
        $mockServerObject.ComputerNamePhysicalNetBIOS = 'Server1'
        $mockServerObject.ServiceName = 'MSSQLSERVER'
        $mockServerObject.ConnectionContext = $mockConnectionContextObject
    }

    BeforeEach {
        Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter -MockWith { $false }
        Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter -MockWith { $false }
        Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter -MockWith { $false }
        Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter -MockWith { $false }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-ImpersonatePermissions').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-ImpersonatePermissions'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [[-SecurableName] <string>] [<CommonParameters>]'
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

    Context 'When impersonate permissions are present for the login' {
        It 'Should return true when the impersonate any login permissions are present for the login' {
            Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter -MockWith { $true }
            Test-ImpersonatePermissions -ServerObject $mockServerObject | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter -Scope It -Times 1
        }

        It 'Should return true when the control server permissions are present for the login' {
            Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter -MockWith { $true }
            Test-ImpersonatePermissions -ServerObject $mockServerObject | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter -Scope It -Times 1
        }

        It 'Should return true when the impersonate login permissions are present for the login' {
            Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter -MockWith { $true }
            Test-ImpersonatePermissions -ServerObject $mockServerObject -SecurableName 'Login1' | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter -Scope It -Times 1
        }

        It 'Should return true when the control login permissions are present for the login' {
            Mock -CommandName Test-LoginEffectivePermissions -ParameterFilter $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter -MockWith { $true }
            Test-ImpersonatePermissions -ServerObject $mockServerObject -SecurableName 'Login1' | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter -Scope It -Times 1
        }
    }

    Context 'When impersonate permissions are missing for the login' {
        It 'Should return false when the server permissions are missing for the login' {
            Test-ImpersonatePermissions -ServerObject $mockServerObject | Should-BeFalse

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter -Scope It -Times 0
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter -Scope It -Times 0
        }

        It 'Should return false when the login permissions are missing for the login' {
            Test-ImpersonatePermissions -ServerObject $mockServerObject -SecurableName 'Login1' | Should-BeFalse

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateAnyLogin_ParameterFilter -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlServer_ParameterFilter -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ImpersonateLogin_ParameterFilter -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter $mockTestLoginEffectivePermissions_ControlLogin_ParameterFilter -Scope It -Times 1
        }
    }
}
