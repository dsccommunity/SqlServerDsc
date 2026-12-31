[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertFrom-SqlDscDatabasePermission' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    }

    Context 'When converting DatabasePermission objects' {
        Context 'When converting a single permission Grant state' {
            It 'Should return a DatabasePermissionSet with correct permissions set' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect', 'Select')
                    }
                }

                $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                $result.Connect | Should-BeTrue
                $result.Select | Should-BeTrue
                $result.Update | Should-BeFalse
                $result.Insert | Should-BeFalse
                $result.Delete | Should-BeFalse
            }
        }

        Context 'When converting multiple permissions' {
            It 'Should return a DatabasePermissionSet with all specified permissions set' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect', 'Select', 'Update', 'Insert')
                    }
                }

                $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                $result.Connect | Should-BeTrue
                $result.Select | Should-BeTrue
                $result.Update | Should-BeTrue
                $result.Insert | Should-BeTrue
                $result.Delete | Should-BeFalse
                $result.Alter | Should-BeFalse
            }
        }

        Context 'When converting permission with GrantWithGrant state' {
            It 'Should return a DatabasePermissionSet with correct permissions set regardless of state' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'GrantWithGrant'
                        Permission = @('Alter', 'CreateTable')
                    }
                }

                $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                $result.Alter | Should-BeTrue
                $result.CreateTable | Should-BeTrue
                $result.Connect | Should-BeFalse
                $result.Select | Should-BeFalse
            }
        }

        Context 'When converting permission with Deny state' {
            It 'Should return a DatabasePermissionSet with correct permissions set regardless of state' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'Deny'
                        Permission = @('Delete', 'Execute')
                    }
                }

                $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                $result.Delete | Should-BeTrue
                $result.Execute | Should-BeTrue
                $result.Connect | Should-BeFalse
                $result.Select | Should-BeFalse
            }
        }

        Context 'When using pipeline input' {
            It 'Should accept DatabasePermission objects from the pipeline' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect', 'ViewDefinition')
                    }
                }

                $result = $databasePermission | ConvertFrom-SqlDscDatabasePermission -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                $result.Connect | Should-BeTrue
                $result.ViewDefinition | Should-BeTrue
                $result.Select | Should-BeFalse
            }
        }

        Context 'When processing multiple DatabasePermission objects through pipeline' {
            It 'Should process each permission object and combine them into single DatabasePermissionSet object' {
                $databasePermissions = InModuleScope -ScriptBlock {
                    @(
                        [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = @('Connect')
                        },
                        [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = @('Select', 'Update')
                        }
                    )
                }

                $result = $databasePermissions | ConvertFrom-SqlDscDatabasePermission -ErrorAction 'Stop'

                # The command combines all permissions into a single DatabasePermissionSet
                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])

                # All permissions from both objects should be set to true
                $result.Connect | Should-BeTrue
                $result.Select | Should-BeTrue
                $result.Update | Should-BeTrue
                $result.Insert | Should-BeFalse
                $result.Delete | Should-BeFalse
            }
        }

        # Context 'When converting with empty permission array' {
        #     It 'Should return a DatabasePermissionSet with no permissions set' {
        #         $databasePermission = InModuleScope -ScriptBlock {
        #             [DatabasePermission] @{
        #                 State      = 'Grant'
        #                 Permission = @()
        #             }
        #         }

        #         # Verify the DatabasePermission object was created successfully
        #         $databasePermission | Should -Not -BeNullOrEmpty
        #         $databasePermission.State | Should -Be 'Grant'
        #         $databasePermission.Permission | Should -HaveCount 0

        #         $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

        #         # TODO: This fails with: "Expected a value, but got $null or empty", but the unit tests pass.
        #         $result | Should -Not -BeNullOrEmpty
        #         $result | Should -BeOfType [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]
        #         $result.Connect | Should -BeFalse
        #         $result.Select | Should -BeFalse
        #         $result.Update | Should -BeFalse
        #         $result.Insert | Should -BeFalse
        #         $result.Delete | Should -BeFalse
        #     }
        # }

        Context 'When verifying SMO object compatibility' {
            It 'Should return a DatabasePermissionSet that can be used with SMO database operations' {
                $databasePermission = InModuleScope -ScriptBlock {
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect', 'Select')
                    }
                }

                $result = ConvertFrom-SqlDscDatabasePermission -Permission $databasePermission -ErrorAction 'Stop'

                # Verify the result has the expected SMO properties
                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])

                # Verify it has the correct SMO properties and methods available
                $result | Get-Member -Name 'Connect' -MemberType Property | Should-BeTruthy
                $result | Get-Member -Name 'Select' -MemberType Property | Should-BeTruthy
                $result | Get-Member -Name 'ToString' -MemberType Method | Should-BeTruthy

                # Verify ToString() method works
                $result.ToString() | Should-BeTruthy
            }
        }
    }
}
