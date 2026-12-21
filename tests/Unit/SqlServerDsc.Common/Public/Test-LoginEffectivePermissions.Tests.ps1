<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Test-LoginEffectivePermissions' -Tag 'TestLoginEffectivePermissions' {
    BeforeAll {
        $mockAllServerPermissionsPresent = @(
            'Connect SQL',
            'Alter Any Availability Group',
            'View Server State'
        )

        $mockServerPermissionsMissing = @(
            'Connect SQL',
            'View Server State'
        )

        $mockAllLoginPermissionsPresent = @(
            'View Definition',
            'Impersonate'
        )

        $mockLoginPermissionsMissing = @(
            'View Definition'
        )

        $mockInvokeQueryPermissionsSet = @() # Will be set dynamically in the check

        $mockInvokeQueryPermissionsResult = {
            return New-Object -TypeName PSObject -Property @{
                Tables = @{
                    Rows = @{
                        permission_name = $mockInvokeQueryPermissionsSet
                    }
                }
            }
        }

        $testLoginEffectiveServerPermissionsParams = @{
            ServerName   = 'Server1'
            InstanceName = 'MSSQLSERVER'
            LoginName        = 'NT SERVICE\ClusSvc'
            Permissions  = @()
        }

        $testLoginEffectiveLoginPermissionsParams = @{
            ServerName     = 'Server1'
            InstanceName   = 'MSSQLSERVER'
            LoginName          = 'NT SERVICE\ClusSvc'
            Permissions    = @()
            SecurableClass = 'LOGIN'
            SecurableName  = 'Login1'
        }
    }

    BeforeEach {
        Mock -CommandName Invoke-SqlDscQuery -MockWith $mockInvokeQueryPermissionsResult
    }

    Context 'When all of the permissions are present' {
        It 'Should return $true when the desired server permissions are present' {
            $mockInvokeQueryPermissionsSet = $mockAllServerPermissionsPresent.Clone()
            $testLoginEffectiveServerPermissionsParams.Permissions = $mockAllServerPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveServerPermissionsParams | Should-BeTrue

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }

        It 'Should return $true when the desired login permissions are present' {
            $mockInvokeQueryPermissionsSet = $mockAllLoginPermissionsPresent.Clone()
            $testLoginEffectiveLoginPermissionsParams.Permissions = $mockAllLoginPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveLoginPermissionsParams | Should-BeTrue

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }
    }

    Context 'When a permission is missing' {
        It 'Should return $false when the desired server permissions are not present' {
            $mockInvokeQueryPermissionsSet = $mockServerPermissionsMissing.Clone()
            $testLoginEffectiveServerPermissionsParams.Permissions = $mockAllServerPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveServerPermissionsParams | Should-BeFalse

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }

        It 'Should return $false when the specified login has no server permissions assigned' {
            $mockInvokeQueryPermissionsSet = @()
            $testLoginEffectiveServerPermissionsParams.Permissions = $mockAllServerPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveServerPermissionsParams | Should-BeFalse

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }

        It 'Should return $false when the desired login permissions are not present' {
            $mockInvokeQueryPermissionsSet = $mockLoginPermissionsMissing.Clone()
            $testLoginEffectiveLoginPermissionsParams.Permissions = $mockAllLoginPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveLoginPermissionsParams | Should-BeFalse

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }

        It 'Should return $false when the specified login has no login permissions assigned' {
            $mockInvokeQueryPermissionsSet = @()
            $testLoginEffectiveLoginPermissionsParams.Permissions = $mockAllLoginPermissionsPresent.Clone()

            Test-LoginEffectivePermissions @testLoginEffectiveLoginPermissionsParams | Should-BeFalse

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }
    }
}
