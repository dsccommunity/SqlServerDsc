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

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-LoginEffectivePermissions').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-LoginEffectivePermissions'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerName] <string> [-InstanceName] <string> [-LoginName] <string> [-Permissions] <string[]> [[-SecurableClass] <string>] [[-SecurableName] <string>] [<CommonParameters>]'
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

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-LoginEffectivePermissions'
                MockParameterName  = 'SecurableClass'
                MockExpectedValues = @('SERVER', 'LOGIN')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }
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
