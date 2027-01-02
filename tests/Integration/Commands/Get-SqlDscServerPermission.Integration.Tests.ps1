[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscServerPermission' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'

        $mockSqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential
    }

    AfterAll {
        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject
    }

    Context 'When connecting to SQL Server instance' {
        Context 'When reading all explicit server permissions' {
            BeforeAll {
                $testLoginName = $null
                $testRoleName = $null
                $testSuffix = [System.Guid]::NewGuid().ToString('N')
                $newLoginName = "SqlDscPermissionLogin_$testSuffix"
                $newRoleName = "SqlDscPermissionRole_$testSuffix"

                $script:serverObject.Logins.Refresh()
                $script:serverObject.Roles.Refresh()

                if ($script:serverObject.Logins.Contains($newLoginName) -or $script:serverObject.Roles.Contains($newRoleName))
                {
                    throw 'A temporary permission test principal already exists.'
                }

                $testLoginParameters = @{
                    ServerObject   = $script:serverObject
                    Name           = $newLoginName
                    SqlLogin       = $true
                    SecurePassword = ConvertTo-SecureString -String 'P@ssw0rd123!' -AsPlainText -Force
                    Force          = $true
                    ErrorAction    = 'Stop'
                }

                $testLoginName = $newLoginName
                New-SqlDscLogin @testLoginParameters

                $testRoleName = $newRoleName
                $null = New-SqlDscRole -ServerObject $script:serverObject -Name $testRoleName -Force -ErrorAction 'Stop'

                $viewServerState = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $viewServerState.ViewServerState = $true
                $script:serverObject.Grant($viewServerState, $testLoginName, $true)

                $alterTrace = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $alterTrace.AlterTrace = $true
                $script:serverObject.Deny($alterTrace, $testLoginName)

                $createEndpoint = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $createEndpoint.CreateEndpoint = $true
                $script:serverObject.Grant($createEndpoint, $testRoleName)
            }

            AfterAll {
                $testPrincipals = @(
                    @{
                        Name       = $testRoleName
                        Collection = 'Roles'
                    }
                    @{
                        Name       = $testLoginName
                        Collection = 'Logins'
                    }
                )

                $cleanupErrors = @(
                    foreach ($testPrincipal in $testPrincipals)
                    {
                        if ($testPrincipal.Name)
                        {
                            try
                            {
                                $principalCollection = $script:serverObject.($testPrincipal.Collection)
                                $principalCollection.Refresh()
                                $principal = $principalCollection.get_Item($testPrincipal.Name)

                                if ($null -ne $principal)
                                {
                                    try
                                    {
                                        $principal.Drop()
                                    }
                                    catch
                                    {
                                        $_.Exception
                                    }

                                    $principalCollection.Refresh()

                                    if ($null -ne $principalCollection.get_Item($testPrincipal.Name))
                                    {
                                        throw "The permission test principal '$($testPrincipal.Name)' still exists after cleanup."
                                    }
                                }
                            }
                            catch
                            {
                                $_.Exception
                            }
                        }
                    }
                )

                if ($cleanupErrors.Count -gt 0)
                {
                    throw [System.AggregateException]::new(
                        'Could not remove permission test principals.',
                        [System.Exception[]] $cleanupErrors
                    )
                }
            }

            It 'Should return login and role assignments without changing them' {
                $beforeRead = $script:serverObject.EnumServerPermissions($testLoginName) +
                    $script:serverObject.EnumServerPermissions($testRoleName)
                $testGrantees = @($testLoginName, $testRoleName)

                $permissions = $script:serverObject | Get-SqlDscServerPermission -ErrorAction 'Stop'

                $testAssignments = $permissions | Where-Object -FilterScript { $testGrantees -ccontains $_.Grantee }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $testLoginName -and $_.PermissionState -eq 'GrantWithGrant' -and $_.PermissionType.ViewServerState
                }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $testLoginName -and $_.PermissionState -eq 'Deny' -and $_.PermissionType.AlterTrace
                }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $testRoleName -and $_.PermissionState -eq 'Grant' -and $_.PermissionType.CreateEndpoint
                }

                $afterRead = $script:serverObject.EnumServerPermissions($testLoginName) +
                    $script:serverObject.EnumServerPermissions($testRoleName)
                $assignmentProperties = @('Grantee', 'PermissionState', { $_.PermissionType.ToString() })

                $testAssignments | Should-BeCollection -Count $beforeRead.Count
                Compare-Object -ReferenceObject $beforeRead -DifferenceObject $testAssignments -Property $assignmentProperties |
                    Should-BeNull
                Compare-Object -ReferenceObject $beforeRead -DifferenceObject $afterRead -Property $assignmentProperties |
                    Should-BeNull
            }
        }

        Context 'When getting permissions for valid SQL logins' {
            It 'Should return permissions for sa login' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for sa login using pipeline' {
                $result = $script:serverObject | Get-SqlDscServerPermission -Name 'sa'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }
        }

        Context 'When getting permissions for valid Windows logins' {
            It 'Should return permissions for SqlAdmin Windows login' {
                $windowsLogin = '{0}\SqlAdmin' -f (Get-ComputerName)
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name $windowsLogin

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for NT AUTHORITY\SYSTEM login' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NT AUTHORITY\SYSTEM'

                $result | Should-BeTruthy
                $result | Should-HaveType ([System.Object[]])
                $result[0] | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }
        }

        Context 'When getting permissions for valid server roles' {
            It 'Should return permissions for public server role' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'public'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for SqlDscIntegrationTestRole_Persistent server role' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])

                # Verify that the CreateEndpoint permission granted by Grant-SqlDscServerPermission test is present
                $createEndpointPermission = $result | Where-Object { $_.PermissionType.CreateEndpoint -eq $true }
                $createEndpointPermission | Should-BeTruthy -Because 'CreateEndpoint permission should have been granted by Grant-SqlDscServerPermission integration test'
                $createEndpointPermission.PermissionState | Should-Be 'Grant'
            }
        }

        Context 'When getting permissions for invalid principals' {
            It 'Should throw error for non-existent login with ErrorAction Stop' {
                $null = { Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NonExistentLogin123' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should return null for non-existent login with ErrorAction SilentlyContinue' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NonExistentLogin123' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }

            It 'Should throw error for non-existent server role with ErrorAction Stop' {
                $null = { Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NonExistentRole123' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should return null for non-existent server role with ErrorAction SilentlyContinue' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NonExistentRole123' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }
        }

        Context 'When verifying permission properties' {
            BeforeAll {
                # Get permissions for a known principal that should have permissions
                $script:testPermissions = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'
            }

            It 'Should return ServerPermissionInfo objects with PermissionState property' {
                $script:testPermissions | Should-BeTruthy

                foreach ($permission in $script:testPermissions) {
                    @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.PermissionState)
                }
            }

            It 'Should return ServerPermissionInfo objects with PermissionType property' {
                $script:testPermissions | Should-BeTruthy

                foreach ($permission in $script:testPermissions) {
                    $permission.PermissionType | Should-BeTruthy
                    $permission.PermissionType | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionSet])
                }
            }
        }

        Context 'When using PrincipalType parameter' {
            It 'Should return permissions for sa login when PrincipalType is Login' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -PrincipalType 'Login'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for SqlDscIntegrationTestRole_Persistent role when PrincipalType is Role' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent' -PrincipalType 'Role'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for sa login when PrincipalType is both Login and Role' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -PrincipalType 'Login', 'Role'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should throw error when looking for login as role' {
                $null = { Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -PrincipalType 'Role' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should throw error when looking for role as login' {
                $null = { Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent' -PrincipalType 'Login' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should return null when looking for login as role with SilentlyContinue' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -PrincipalType 'Role' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }

            It 'Should return null when looking for role as login with SilentlyContinue' {
                $result = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent' -PrincipalType 'Login' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }
        }

        Context 'When using Login parameter set' {
            It 'Should return permissions for sa login using Login object' {
                $loginObject = Get-SqlDscLogin -ServerObject $script:serverObject -Name 'sa'
                $result = Get-SqlDscServerPermission -Login $loginObject

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for sa login using Login object from pipeline' {
                $loginObject = Get-SqlDscLogin -ServerObject $script:serverObject -Name 'sa'
                $result = $loginObject | Get-SqlDscServerPermission

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for Windows login using Login object' {
                $windowsLogin = '{0}\SqlAdmin' -f (Get-ComputerName)
                $loginObject = Get-SqlDscLogin -ServerObject $script:serverObject -Name $windowsLogin
                $result = Get-SqlDscServerPermission -Login $loginObject

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for multiple logins using pipeline' {
                $loginObjects = @(
                    Get-SqlDscLogin -ServerObject $script:serverObject -Name 'sa'
                    Get-SqlDscLogin -ServerObject $script:serverObject -Name 'NT AUTHORITY\SYSTEM'
                )
                $result = $loginObjects | Get-SqlDscServerPermission

                $result | Should-BeTruthy
                $result | Should-HaveType ([System.Object[]])
                $result[0] | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
                $result.Count | Should-BeGreaterThan 1
            }
        }

        Context 'When using ServerRole parameter set' {
            It 'Should return permissions for SqlDscIntegrationTestRole_Persistent role using ServerRole object' {
                $roleObject = Get-SqlDscRole -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'
                $result = Get-SqlDscServerPermission -ServerRole $roleObject

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for SqlDscIntegrationTestRole_Persistent role using ServerRole object from pipeline' {
                $roleObject = Get-SqlDscRole -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'
                $result = $roleObject | Get-SqlDscServerPermission

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for public role using ServerRole object' {
                $roleObject = Get-SqlDscRole -ServerObject $script:serverObject -Name 'public'
                $result = Get-SqlDscServerPermission -ServerRole $roleObject

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
            }

            It 'Should return permissions for multiple server roles using pipeline' {
                $roleObjects = @(
                    Get-SqlDscRole -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'
                    Get-SqlDscRole -ServerObject $script:serverObject -Name 'public'
                )
                $result = $roleObjects | Get-SqlDscServerPermission

                $result | Should-BeTruthy
                $result | Should-HaveType ([System.Object[]])
                $result[0] | Should-HaveType ([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo])
                $result.Count | Should-BeGreaterThan 1
            }
        }

        Context 'When comparing parameter sets' {
            It 'Should return same permissions for sa login using different parameter sets' {
                # Get permissions using ByName parameter set
                $resultByName = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa'

                # Get permissions using Login parameter set
                $loginObject = Get-SqlDscLogin -ServerObject $script:serverObject -Name 'sa'
                $resultByLogin = Get-SqlDscServerPermission -Login $loginObject

                # Compare results
                $resultByName.Count | Should-Be $resultByLogin.Count

                # Compare each permission (assuming they are returned in the same order)
                for ($i = 0; $i -lt $resultByName.Count; $i++) {
                    $resultByName[$i].PermissionState | Should-Be $resultByLogin[$i].PermissionState
                    # Note: Permission type comparison is complex due to object structure
                }
            }

            It 'Should return same permissions for SqlDscIntegrationTestRole_Persistent role using different parameter sets' {
                # Get permissions using ByName parameter set
                $resultByName = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'

                # Get permissions using ServerRole parameter set
                $roleObject = Get-SqlDscRole -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent'
                $resultByRole = Get-SqlDscServerPermission -ServerRole $roleObject

                # Compare results
                $resultByName.Count | Should-Be $resultByRole.Count

                # Compare each permission (assuming they are returned in the same order)
                for ($i = 0; $i -lt $resultByName.Count; $i++) {
                    $resultByName[$i].PermissionState | Should-Be $resultByRole[$i].PermissionState
                    # Note: Permission type comparison is complex due to object structure
                }
            }
        }
    }
}
