[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabasePermission' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'

        $mockSqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential

        # Create a test database for the integration tests
        $script:testDatabaseName = 'SqlDscDatabasePermissionTest_' + (Get-Random)
        $null = New-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Force -ErrorAction 'Stop'

        # Create a test user in the database for permission testing
        $script:testUserName = 'SqlDscTestUser_' + (Get-Random)
        $testUserSql = "USE [$($script:testDatabaseName)]; CREATE USER [$($script:testUserName)] WITHOUT LOGIN;"
        Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Query $testUserSql -Force -ErrorAction 'Stop'

        # Grant some permissions to the test user for testing
        $grantPermissionSql = "USE [$($script:testDatabaseName)]; GRANT CONNECT, SELECT TO [$($script:testUserName)];"
        Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Query $grantPermissionSql -Force -ErrorAction 'Stop'
    }

    AfterAll {
        # Clean up test database (this will also remove the test user)
        $testDatabase = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -ErrorAction 'SilentlyContinue'
        if ($testDatabase)
        {
            $null = Remove-SqlDscDatabase -DatabaseObject $testDatabase -Force -ErrorAction 'Stop'
        }

        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject
    }

    Context 'When connecting to SQL Server instance' {
        Context 'When reading all assignments in one database' {
            BeforeAll {
                $selectedDatabaseName = 'SqlDscPermissionSelected_' + [System.Guid]::NewGuid().ToString('N')
                $otherDatabaseName = 'SqlDscPermissionOther_' + [System.Guid]::NewGuid().ToString('N')
                $selectedUserName = 'SqlDscPermissionUser_' + [System.Guid]::NewGuid().ToString('N')
                $otherUserName = 'SqlDscOtherUser_' + [System.Guid]::NewGuid().ToString('N')
                $testRoleName = 'SqlDscPermissionRole_' + [System.Guid]::NewGuid().ToString('N')

                $null = New-SqlDscDatabase -ServerObject $script:serverObject -Name $selectedDatabaseName -Force -ErrorAction 'Stop'
                $null = New-SqlDscDatabase -ServerObject $script:serverObject -Name $otherDatabaseName -Force -ErrorAction 'Stop'

                $queryParameters = @{
                    ServerObject = $script:serverObject
                    Force        = $true
                    ErrorAction  = 'Stop'
                }

                $assignmentQuery = @"
CREATE USER [$selectedUserName] WITHOUT LOGIN;
CREATE ROLE [$testRoleName];
GRANT CONNECT, SELECT TO [$selectedUserName];
GRANT VIEW DEFINITION TO [$selectedUserName] WITH GRANT OPTION;
DENY DELETE TO [$testRoleName];
GRANT SELECT ON SCHEMA::dbo TO [$testRoleName];
"@
                Invoke-SqlDscQuery @queryParameters -DatabaseName $selectedDatabaseName -Query $assignmentQuery

                $otherAssignmentQuery = @"
CREATE USER [$otherUserName] WITHOUT LOGIN;
GRANT SELECT TO [$otherUserName];
"@
                Invoke-SqlDscQuery @queryParameters -DatabaseName $otherDatabaseName -Query $otherAssignmentQuery
            }

            AfterAll {
                $cleanupErrors = @(
                    foreach ($databaseName in @($otherDatabaseName, $selectedDatabaseName))
                    {
                        try
                        {
                            $database = $script:serverObject.Databases.get_Item($databaseName)

                            if ($null -ne $database)
                            {
                                $null = Remove-SqlDscDatabase -DatabaseObject $database -Force -ErrorAction 'Stop'
                            }
                        }
                        catch
                        {
                            $_.Exception
                        }
                    }
                )

                if ($cleanupErrors.Count -gt 0)
                {
                    throw [System.AggregateException]::new(
                        'Could not remove permission test databases.',
                        [System.Exception[]] $cleanupErrors
                    )
                }
            }

            It 'Should return explicit user and role assignments from only the selected database and leave both databases unchanged' {
                $snapshotQuery = @'
SELECT CONCAT(class, ':', major_id, ':', minor_id, ':', grantee_principal_id, ':', grantor_principal_id, ':', type, ':', state) AS Assignment
FROM sys.database_permissions;
'@

                $beforeRead = @{}

                foreach ($databaseName in @($selectedDatabaseName, $otherDatabaseName))
                {
                    $snapshot = Invoke-SqlDscQuery @queryParameters -DatabaseName $databaseName -Query $snapshotQuery -PassThru
                    $beforeRead[$databaseName] = @($snapshot.Tables[0].Rows.Assignment)
                }

                $permissions = $script:serverObject | Get-SqlDscDatabasePermission -DatabaseName $selectedDatabaseName -ErrorAction 'Stop'
                $testAssignments = @($permissions | Where-Object -FilterScript { $_.Grantee -cin @($selectedUserName, $testRoleName) })
                $otherAssignments = @($permissions | Where-Object -FilterScript { $_.Grantee -ceq $otherUserName })
                $namedPermissions = @(Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName $selectedDatabaseName -Name $selectedUserName -ErrorAction 'Stop')

                $testAssignments | Should-BeCollection -Count 4
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $selectedUserName -and $_.PermissionState -eq 'Grant' -and $_.PermissionType.Connect
                }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $selectedUserName -and $_.PermissionState -eq 'Grant' -and $_.PermissionType.Select
                }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $selectedUserName -and $_.PermissionState -eq 'GrantWithGrant' -and $_.PermissionType.ViewDefinition
                }
                $testAssignments | Should-Any -FilterScript {
                    $_.Grantee -ceq $testRoleName -and $_.PermissionState -eq 'Deny' -and $_.PermissionType.Delete
                }
                $otherAssignments | Should-BeCollection -Count 0

                $userAssignments = @($testAssignments | Where-Object -FilterScript { $_.Grantee -ceq $selectedUserName })
                $assignmentProperties = @('Grantee', 'PermissionState', { $_.PermissionType.ToString() })
                $namedPermissions | Should-BeCollection -Count 3
                Compare-Object -ReferenceObject $userAssignments -DifferenceObject $namedPermissions -Property $assignmentProperties |
                    Should-BeNull

                foreach ($databaseName in @($selectedDatabaseName, $otherDatabaseName))
                {
                    $snapshot = Invoke-SqlDscQuery @queryParameters -DatabaseName $databaseName -Query $snapshotQuery -PassThru
                    Should-BeCollection -Actual @($snapshot.Tables[0].Rows.Assignment) -Expected $beforeRead[$databaseName] -IgnoreOrder
                }
            }
        }

        Context 'When getting permissions for valid database principals' {
            It 'Should return permissions for dbo user in master database' {
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'master' -Name 'dbo'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo])
            }

            It 'Should return permissions for dbo user in master database using pipeline' {
                $result = $script:serverObject | Get-SqlDscDatabasePermission -DatabaseName 'master' -Name 'dbo'

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo])
            }

            It 'Should return permissions for public role in master database' {
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'master' -Name 'public'

                $result | Should-BeTruthy
                $result | Should-HaveType ([System.Object[]])
                $result[0] | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo])
            }

            It 'Should return permissions for test user in test database' {
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Name $script:testUserName

                $result | Should-BeTruthy
                $result | Should-HaveType ([System.Object[]])
                $result[0] | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo])

                # Verify that the Connect and Select permissions we granted are present
                $connectPermission = $result | Where-Object { $_.PermissionType.Connect -eq $true }
                $selectPermission = $result | Where-Object { $_.PermissionType.Select -eq $true }

                $connectPermission | Should-BeTruthy -Because 'Connect permission should have been granted to test user'
                $connectPermission.PermissionState | Should-Be 'Grant'

                $selectPermission | Should-BeTruthy -Because 'Select permission should have been granted to test user'
                $selectPermission.PermissionState | Should-Be 'Grant'
            }
        }

        Context 'When getting permissions for invalid principals' {
            It 'Should throw error for non-existent database with ErrorAction Stop' {
                $null = { Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'NonExistentDatabase123' -Name 'dbo' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should return null for non-existent database with ErrorAction SilentlyContinue' {
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'NonExistentDatabase123' -Name 'dbo' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }

            It 'Should throw error for non-existent principal with ErrorAction Stop' {
                $null = { Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'master' -Name 'NonExistentUser123' -ErrorAction 'Stop' } |
                    Should-Throw
            }

            It 'Should return null for non-existent principal with ErrorAction SilentlyContinue' {
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName 'master' -Name 'NonExistentUser123' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy
            }
        }

        Context 'When verifying permission properties' {
            BeforeAll {
                # Get permissions for a known principal that should have permissions
                $script:testPermissions = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Name $script:testUserName
            }

            It 'Should return DatabasePermissionInfo objects with PermissionState property' {
                $script:testPermissions | Should-BeTruthy

                foreach ($permission in $script:testPermissions) {
                    @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.PermissionState)
                }
            }

            It 'Should return DatabasePermissionInfo objects with PermissionType property' {
                $script:testPermissions | Should-BeTruthy

                foreach ($permission in $script:testPermissions) {
                    $permission.PermissionType | Should-BeTruthy
                    $permission.PermissionType | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet])
                }
            }

            It 'Should return DatabasePermissionInfo objects with Grantee property' {
                $script:testPermissions | Should-BeTruthy

                foreach ($permission in $script:testPermissions) {
                    $permission.Grantee | Should-Be $script:testUserName
                }
            }
        }

        Context 'When working with built-in database roles' {
            BeforeEach {
                $script:customRoleName = $null
            }

            AfterEach {
                # Clean up the custom role if it was created
                if ($script:customRoleName)
                {
                    $dropRoleSql = "USE [$($script:testDatabaseName)]; DROP ROLE [$script:customRoleName];"
                    Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Query $dropRoleSql -Force -ErrorAction 'SilentlyContinue'
                }
            }

            It 'Should return permissions for db_datareader role' {
                # Note: The command excludes fixed roles by default, so this should return null or empty
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Name 'db_datareader' -ErrorAction 'SilentlyContinue'

                # Fixed roles are excluded by default, so result should be null
                $result | Should-BeFalsy
            }

            It 'Should work with non-fixed database roles when they exist' {
                # Create a custom database role for testing
                $script:customRoleName = 'TestRole_' + (Get-Random)
                $createRoleSql = "USE [$($script:testDatabaseName)]; CREATE ROLE [$script:customRoleName];"
                Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Query $createRoleSql -Force -ErrorAction 'Stop'

                # Grant a permission to the custom role
                $grantRolePermissionSql = "USE [$($script:testDatabaseName)]; GRANT CONNECT TO [$script:customRoleName];"
                Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Query $grantRolePermissionSql -Force -ErrorAction 'Stop'

                # Test getting permissions for the custom role
                $result = Get-SqlDscDatabasePermission -ServerObject $script:serverObject -DatabaseName $script:testDatabaseName -Name $script:customRoleName -Refresh

                $result | Should-BeTruthy
                $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo])

                # Verify the Connect permission we granted is present
                $connectPermission = $result | Where-Object { $_.PermissionType.Connect -eq $true }
                $connectPermission | Should-BeTruthy
                $connectPermission.PermissionState | Should-Be 'Grant'
            }
        }
    }
}
