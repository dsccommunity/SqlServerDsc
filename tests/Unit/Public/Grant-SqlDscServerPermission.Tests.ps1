[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Grant-SqlDscServerPermission' -Tag 'Public' {
    Context 'When testing parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'Login'
                ExpectedParameters = '-Login <Login> -Permission <SqlServerPermission[]> [-WithGrant] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'ServerRole'
                ExpectedParameters = '-ServerRole <ServerRole> -Permission <SqlServerPermission[]> [-WithGrant] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Grant-SqlDscServerPermission').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When testing parameter properties' {
        It 'Should have Login as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Grant-SqlDscServerPermission').Parameters['Login']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerRole as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Grant-SqlDscServerPermission').Parameters['ServerRole']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Permission as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Grant-SqlDscServerPermission').Parameters['Permission']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Force as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Grant-SqlDscServerPermission').Parameters['Force']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have WithGrant as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Grant-SqlDscServerPermission').Parameters['WithGrant']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }

    Context 'When granting permissions successfully' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            # Mock the Grant method on the server object
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Grant' -Value {
                param($PermissionSet, $PrincipalName, $GrantWithGrant)
                # Do nothing - just succeed
            } -Force
        }

        It 'Should grant permissions to a login' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = Grant-SqlDscServerPermission -Login $mockLogin -Permission ConnectSql -Force
            }
        }

        It 'Should grant permissions to a server role' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $null = Grant-SqlDscServerPermission -ServerRole $mockServerRole -Permission ConnectSql -Force
            }
        }

        It 'Should handle GrantWithGrant state correctly' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = Grant-SqlDscServerPermission -Login $mockLogin -Permission ConnectSql -WithGrant -Force
            }
        }
    }

    Context 'When granting permissions fails' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'

            # Mock the Grant method to throw an error
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Grant' -Value {
                param($PermissionSet, $PrincipalName, $GrantWithGrant)
                throw 'Mocked Grant failure'
            } -Force
        }

        It 'Should throw a descriptive error when operation fails' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = { Grant-SqlDscServerPermission -Login $mockLogin -Permission ConnectSql -Force } |
                    Should-Throw -ExceptionMessage '*Failed to grant server permissions*'
            }
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            # Mock the Grant method on the server object
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Grant' -Value {
                param($PermissionSet, $PrincipalName, $GrantWithGrant)
                # Do nothing - just succeed
            } -Force
        }

        It 'Should accept Login from pipeline' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = $mockLogin | Grant-SqlDscServerPermission -Permission ConnectSql -Force
            }
        }

        It 'Should accept ServerRole from pipeline' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $null = $mockServerRole | Grant-SqlDscServerPermission -Permission ConnectSql -Force
            }
        }
    }
}
