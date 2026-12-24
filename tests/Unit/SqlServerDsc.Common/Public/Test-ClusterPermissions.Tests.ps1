<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Test-ClusterPermissions' -Tag 'TestClusterPermissions' {
    BeforeAll {
        Mock -CommandName Test-LoginEffectivePermissions -MockWith {
            $mockClusterServicePermissionsPresent
        } -ParameterFilter {
            $LoginName -eq $clusterServiceName
        }

        Mock -CommandName Test-LoginEffectivePermissions -MockWith {
            $mockSystemPermissionsPresent
        } -ParameterFilter {
            $LoginName -eq $systemAccountName
        }

        $clusterServiceName = 'NT SERVICE\ClusSvc'
        $systemAccountName = 'NT AUTHORITY\System'
    }

    BeforeEach {
        $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
        $mockServerObject.NetName = 'TestServer'
        $mockServerObject.ServiceName = 'MSSQLSERVER'

        $mockLogins = @{
            $clusterServiceName = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Login -ArgumentList $mockServerObject, $clusterServiceName
            $systemAccountName  = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Login -ArgumentList $mockServerObject, $systemAccountName
        }

        $mockServerObject.Logins = $mockLogins

        $mockClusterServicePermissionsPresent = $false
        $mockSystemPermissionsPresent = $false
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-ClusterPermissions').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-ClusterPermissions'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [<CommonParameters>]'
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
            $mockOutputTypes = @((Get-Command -Name 'Test-ClusterPermissions').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }

    Context 'When the cluster does not have permissions to the instance' {
        It "Should throw the correct error when the logins '$($clusterServiceName)' or '$($systemAccountName)' are absent" {
            $mockServerObject.Logins = @{}

            $null = { Test-ClusterPermissions -ServerObject $mockServerObject } | Should-Throw -ExceptionMessage ( "The cluster does not have permissions to manage the Availability Group on '{0}\{1}'. Grant 'Connect SQL', 'Alter Any Availability Group', and 'View Server State' to either '$($clusterServiceName)' or '$($systemAccountName)'. (SQLCOMMON0049)" -f $mockServerObject.NetName, $mockServerObject.ServiceName )

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $clusterServiceName
            } -Scope It -Times 0
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $systemAccountName
            } -Scope It -Times 0
        }

        It "Should throw the correct error when the logins '$($clusterServiceName)' and '$($systemAccountName)' do not have permissions to manage availability groups" {
            $null = { Test-ClusterPermissions -ServerObject $mockServerObject } | Should-Throw -ExceptionMessage ( "The cluster does not have permissions to manage the Availability Group on '{0}\{1}'. Grant 'Connect SQL', 'Alter Any Availability Group', and 'View Server State' to either '$($clusterServiceName)' or '$($systemAccountName)'. (SQLCOMMON0049)" -f $mockServerObject.NetName, $mockServerObject.ServiceName )

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $clusterServiceName
            } -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $systemAccountName
            } -Scope It -Times 1
        }
    }

    Context 'When the cluster has permissions to the instance' {
        It "Should return NullOrEmpty when 'NT SERVICE\ClusSvc' is present and has the permissions to manage availability groups" {
            $mockClusterServicePermissionsPresent = $true

            Test-ClusterPermissions -ServerObject $mockServerObject | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $clusterServiceName
            } -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $systemAccountName
            } -Scope It -Times 0
        }

        It "Should return NullOrEmpty when 'NT AUTHORITY\System' is present and has the permissions to manage availability groups" {
            $mockSystemPermissionsPresent = $true

            Test-ClusterPermissions -ServerObject $mockServerObject | Should-BeTrue

            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $clusterServiceName
            } -Scope It -Times 1
            Should-Invoke -CommandName Test-LoginEffectivePermissions -Exactly -ParameterFilter {
                $LoginName -eq $systemAccountName
            } -Scope It -Times 1
        }
    }
}
