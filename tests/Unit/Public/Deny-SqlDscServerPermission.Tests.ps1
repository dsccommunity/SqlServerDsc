[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Deny-SqlDscServerPermission' -Tag 'Public' {
    Context 'When testing parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Deny-SqlDscServerPermission').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Deny-SqlDscServerPermission'
                MockParameterSetName   = 'Login'
                MockExpectedParameters = '-Login <Login> -Permission <SqlServerPermission[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Deny-SqlDscServerPermission'
                MockParameterSetName   = 'ServerRole'
                MockExpectedParameters = '-ServerRole <ServerRole> -Permission <SqlServerPermission[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Deny-SqlDscServerPermission'
                MockParameterSetName           = 'Login'
                MockExpectedPipelineParameters = @('Login')
            }
            @{
                MockCommandName                = 'Deny-SqlDscServerPermission'
                MockParameterSetName           = 'ServerRole'
                MockExpectedPipelineParameters = @('ServerRole')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Deny-SqlDscServerPermission').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    Context 'When denying permissions successfully' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            # Mock the Deny method on the server object
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Deny' -Value {
                param($PermissionSet, $PrincipalName)
                # Do nothing - just succeed
            } -Force
        }

        It 'Should deny permissions to a login' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = Deny-SqlDscServerPermission -Login $mockLogin -Permission ConnectSql -Force
            }
        }

        It 'Should deny permissions to a server role' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $null = Deny-SqlDscServerPermission -ServerRole $mockServerRole -Permission ConnectSql -Force
            }
        }
    }

    Context 'When denying permissions fails' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'

            # Mock the Deny method to throw an error
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Deny' -Value {
                param($PermissionSet, $PrincipalName)
                throw 'Mocked Deny failure'
            } -Force
        }

        It 'Should throw a descriptive error when operation fails' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = { Deny-SqlDscServerPermission -Login $mockLogin -Permission ConnectSql -Force } |
                    Should-Throw -ExceptionMessage '*Failed to deny server permissions*'
            }
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            # Mock the Deny method on the server object
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name 'Deny' -Value {
                param($PermissionSet, $PrincipalName)
                # Do nothing - just succeed
            } -Force
        }

        It 'Should accept Login from pipeline' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = $mockLogin | Deny-SqlDscServerPermission -Permission ConnectSql -Force
            }
        }

        It 'Should accept ServerRole from pipeline' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $null = $mockServerRole | Deny-SqlDscServerPermission -Permission ConnectSql -Force
            }
        }
    }
}
