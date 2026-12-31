[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

# NOTE: This integration test focuses on validating the ConvertFrom-SqlDscServerPermission command
# in a realistic environment. Since this is a conversion utility that doesn't directly interact
# with SQL Server, it tests the command's functionality with real ServerPermission objects
# rather than requiring SQL Server connectivity.
Describe 'ConvertFrom-SqlDscServerPermission' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    }

    Context 'When converting ServerPermission objects in integration environment' {
        It 'Should convert single permission correctly' {
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'Grant'
                    Permission = @('ConnectSql')
                }
            }

            $result = ConvertFrom-SqlDscServerPermission -Permission $serverPermission -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
            $result.ConnectSql | Should-BeTrue
            $result.ViewServerState | Should-BeFalse
        }

        It 'Should convert multiple permissions correctly' {
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'Grant'
                    Permission = @('ConnectSql', 'ViewServerState', 'AlterAnyLogin')
                }
            }

            $result = ConvertFrom-SqlDscServerPermission -Permission $serverPermission -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
            $result.ConnectSql | Should-BeTrue
            $result.ViewServerState | Should-BeTrue
            $result.AlterAnyLogin | Should-BeTrue
            $result.ControlServer | Should-BeFalse
        }

        It 'Should convert permission using pipeline input' {
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'Grant'
                    Permission = @('ViewAnyDatabase', 'CreateAnyDatabase')
                }
            }

            $result = $serverPermission | ConvertFrom-SqlDscServerPermission -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
            $result.ViewAnyDatabase | Should-BeTrue
            $result.CreateAnyDatabase | Should-BeTrue
            $result.ConnectSql | Should-BeFalse
        }

        It 'Should convert permissions correctly regardless of state' {
            # Test with GrantWithGrant state
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'GrantWithGrant'
                    Permission = @('AlterSettings', 'CreateEndpoint')
                }
            }

            $result = ConvertFrom-SqlDscServerPermission -Permission $serverPermission -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
            $result.AlterSettings | Should-BeTrue
            $result.CreateEndpoint | Should-BeTrue
            $result.ConnectSql | Should-BeFalse
        }

        It 'Should handle empty permission array correctly' {
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'Grant'
                    Permission = @()
                }
            }

            $result = ConvertFrom-SqlDscServerPermission -Permission $serverPermission -ErrorAction 'Stop'

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
            $result.ConnectSql | Should-BeFalse
            $result.ViewServerState | Should-BeFalse
            $result.ControlServer | Should-BeFalse
        }

        It 'Should convert multiple ServerPermission objects through pipeline into single combined set' {
            $serverPermissions = InModuleScope -ScriptBlock {
                @(
                    [ServerPermission] @{
                        State = 'Grant'
                        Permission = @('ConnectSql')
                    },
                    [ServerPermission] @{
                        State = 'Deny'
                        Permission = @('ViewServerState', 'AlterTrace')
                    }
                )
            }

            $result = $serverPermissions | ConvertFrom-SqlDscServerPermission -ErrorAction 'Stop'

            # The command combines all permissions into a single ServerPermissionSet
            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])

            # All permissions from both objects should be set to true
            $result.ConnectSql | Should-BeTrue
            $result.ViewServerState | Should-BeTrue
            $result.AlterTrace | Should-BeTrue
        }

        It 'Should create compatible ServerPermissionSet for SQL Server permission operations' {
            # Test with realistic permissions commonly used in SQL Server administration
            $serverPermission = InModuleScope -ScriptBlock {
                [ServerPermission] @{
                    State = 'Grant'
                    Permission = @('ConnectSql', 'ViewServerState', 'CreateAnyDatabase', 'AlterAnyLogin')
                }
            }

            $result = ConvertFrom-SqlDscServerPermission -Permission $serverPermission -ErrorAction 'Stop'

            # Verify this creates a valid ServerPermissionSet that could be used with SQL Server SMO
            $result | Should-BeTruthy
            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])

            # Verify all specified permissions are set to true
            $result.ConnectSql | Should-BeTrue
            $result.ViewServerState | Should-BeTrue
            $result.CreateAnyDatabase | Should-BeTrue
            $result.AlterAnyLogin | Should-BeTrue

            # Verify unspecified permissions remain false
            $result.ControlServer | Should-BeFalse
            $result.Shutdown | Should-BeFalse
            $result.ViewAnyDefinition | Should-BeFalse
        }
    }
}
