[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsDatabasePrincipal' -Tag 'Public' {
    Context 'When the database lookup fails' {
        It 'Should report both failures and still check the next server' {
            $mockGetterError = [System.InvalidOperationException]::new('Database collection read failed')
            $mockIndexerError = [System.InvalidOperationException]::new('Database name lookup failed')
            $mockServerWithFailedGetter = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockUnavailableCollection = $mockServerWithFailedGetter.Databases
            $mockServerWithFailedGetter.MockDatabasesException = $mockGetterError
            $mockServerWithFailedIndexer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithFailedIndexer.Databases.MockNamedLookupException = $mockIndexerError
            $mockAvailableServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockAvailableServer, 'Inventory')
            $mockUsers = [Microsoft.SqlServer.Management.Smo.UserCollection]::new()
            $mockUsers.Add([Microsoft.SqlServer.Management.Smo.User]::new($mockDatabase, 'Sales'))
            $mockDatabase | Add-Member -NotePropertyName Users -NotePropertyValue $mockUsers
            $mockAvailableServer.Databases.Add($mockDatabase)
            $mockServers = @($mockServerWithFailedGetter, $mockServerWithFailedIndexer, $mockAvailableServer)

            $records = @($mockServers | Test-SqlDscIsDatabasePrincipal -Name 'Sales' -DatabaseName 'Inventory' -ExcludeRoles -ExcludeApplicationRoles -ErrorAction 'Continue' 2>&1)
            $lookupErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $lookupErrors.Count | Should-Be 2
            $lookupErrors[0].Exception.GetBaseException() | Should-BeSame $mockGetterError
            $lookupErrors[1].Exception.GetBaseException() | Should-BeSame $mockIndexerError
            $result.Count | Should-Be 3
            $result[0] | Should-BeFalse
            $result[1] | Should-BeFalse
            $result[2] | Should-BeTrue
            $mockUnavailableCollection.NamedLookupCalls | Should-Be 0
            $mockServerWithFailedIndexer.Databases.NamedLookupCalls | Should-Be 1
            $mockAvailableServer.Databases.NamedLookupCalls | Should-Be 1
        }
    }

    Context 'When a principal lookup fails' {
        It 'Should report the original error with ErrorAction Stop' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockServer.Databases.Add($mockDatabase)
            $mockUsers = [Microsoft.SqlServer.Management.Smo.UserCollection]::new()
            $mockUsers.MockNamedLookupException = [System.InvalidOperationException]::new('User name lookup failed')
            $mockDatabase | Add-Member -NotePropertyName Users -NotePropertyValue $mockUsers
            $mockRoles = [Microsoft.SqlServer.Management.Smo.DatabaseRoleCollection]::new()
            $mockDatabase | Add-Member -NotePropertyName Roles -NotePropertyValue $mockRoles

            $failure = { Test-SqlDscIsDatabasePrincipal -ServerObject $mockServer -Name 'Sales' -DatabaseName 'Inventory' -ErrorAction 'Stop' } |
                Should-Throw

            $failure.Exception.GetBaseException() | Should-BeSame $mockUsers.MockNamedLookupException
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            $mockUsers.NamedLookupCalls | Should-Be 1
            $mockRoles.NamedLookupCalls | Should-Be 0
        }
    }

    Context 'When the non-fixed role name differs in case' {
        It 'Should use the role collection comparison for each server' {
            $mockServers = foreach ($comparer in @([System.StringComparer]::Ordinal, [System.StringComparer]::OrdinalIgnoreCase))
            {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
                $mockRoles = [Microsoft.SqlServer.Management.Smo.DatabaseRoleCollection]::new()
                $mockRoles.NameComparer = $comparer
                $mockRoles.Add([Microsoft.SqlServer.Management.Smo.DatabaseRole]::new($mockDatabase, 'Sales'))
                $mockDatabase | Add-Member -NotePropertyName Roles -NotePropertyValue $mockRoles
                $mockServer.Databases.Add($mockDatabase)
                $mockServer
            }

            $result = @($mockServers | Test-SqlDscIsDatabasePrincipal -Name 'sales' -DatabaseName 'Inventory' -ExcludeUsers -ExcludeApplicationRoles -ExcludeFixedRoles)

            $result.Count | Should-Be 2
            $result[0] | Should-BeFalse
            $result[1] | Should-BeTrue
            $mockServers[0].Databases.NamedLookupCalls | Should-Be 1
            $mockServers[1].Databases.NamedLookupCalls | Should-Be 1
        }
    }

    Context 'When database does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @(
                        @{
                            'AdventureWorks' = New-Object -TypeName Object
                        }
                    )
                } -PassThru -Force

            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.IsDatabasePrincipal_DatabaseMissing
            }
        }

        It 'Should report a missing prerequisite and return false' {
            $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'SilentlyContinue' -ErrorVariable databaseErrors

            $result | Should-BeFalse
            $databaseErrors[-1].FullyQualifiedErrorId | Should-Be 'TSDISO0001,Test-SqlDscIsDatabasePrincipal'
        }

        It 'Should throw the database error with ErrorAction Stop' {
            $failure = { Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'MissingDatabase')

            $failure.Exception.GetType().Name | Should-Be 'SqlDatabaseNotFoundException'
            $failure.FullyQualifiedErrorId | Should-Be 'TSDISO0001,Test-SqlDscIsDatabasePrincipal'
            $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
            $failure.TargetObject | Should-Be 'MissingDatabase'
        }
    }

    Context 'When database does not have the specified principal' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                return @{
                                    'Zebes\SamusAran' = New-Object -TypeName Object |
                                        Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                return @{
                                    'MyAppRole' = New-Object -TypeName Object |
                                        Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                return @{
                                    'db_datareader'   = New-Object -TypeName Object |
                                        Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                        Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                    'UserDefinedRole' = New-Object -TypeName Object |
                                        Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                        Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                }
                            } -PassThru -Force
                    }
                } -PassThru -Force
        }

        It 'Should return $false' {
            $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UnknownUser'

            $result | Should-BeFalse
        }
    }

    Context 'When database have the specified principal' {
        Context 'When the specified principal is a user' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                    return @{
                                        'Zebes\SamusAran' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                    return @{
                                        'MyAppRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                    return @{
                                        'db_datareader'   = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                        'UserDefinedRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran'

                $result | Should-BeTrue
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should return $true' {
                    $result = $mockServerObject | Test-SqlDscIsDatabasePrincipal -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran'

                    $result | Should-BeTrue
                }
            }

            Context 'When users are excluded from evaluation' {
                It 'Should return $false' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -ExcludeUsers

                    $result | Should-BeFalse
                }
            }

            Context 'When using the Refresh parameter' {
                BeforeAll {
                    $script:refreshCalled = $false

                    $mockServerObjectWithRefresh = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                            return @{
                                'AdventureWorks' = New-Object -TypeName Object |
                                    Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                        return @{
                                            'Zebes\SamusAran' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                        } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:refreshCalled = $true
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            # Mock refresh for ApplicationRoles
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            # Mock refresh for Roles
                                        } -PassThru -Force
                                    } -PassThru -Force
                            } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                # Mock refresh for Databases collection
                                $script:refreshCalled = $true
                            } -PassThru -Force
                        } -PassThru -Force
                }

                It 'Should call Refresh on the database collections when Refresh parameter is specified' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObjectWithRefresh -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -Refresh

                    $result | Should-BeTrue
                    $script:refreshCalled | Should-BeTrue
                }

                It 'Should only refresh Users collection when other types are excluded' {
                    $script:usersRefreshed = $false
                    $script:rolesRefreshed = $false
                    $script:appRolesRefreshed = $false

                    $mockServerObjectOptimized = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                            return @{
                                'AdventureWorks' = New-Object -TypeName Object |
                                    Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                        return @{
                                            'Zebes\SamusAran' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                        } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:usersRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:appRolesRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:rolesRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru -Force
                            } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                # Mock refresh for Databases collection
                            } -PassThru -Force
                        } -PassThru -Force

                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObjectOptimized -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -Refresh -ExcludeRoles -ExcludeApplicationRoles

                    $result | Should-BeTrue
                    $script:usersRefreshed | Should-BeTrue
                    $script:rolesRefreshed | Should-BeFalse
                    $script:appRolesRefreshed | Should-BeFalse
                }

                It 'Should only refresh Roles collection when Users and ApplicationRoles are excluded' {
                    $script:usersRefreshed = $false
                    $script:rolesRefreshed = $false
                    $script:appRolesRefreshed = $false

                    $mockServerObjectOptimized = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                            return @{
                                'AdventureWorks' = New-Object -TypeName Object |
                                    Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:usersRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                        return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:appRolesRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                        return @{
                                            'TestRole' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestRole' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                        } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                            $script:rolesRefreshed = $true
                                        } -PassThru -Force
                                    } -PassThru -Force
                            } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                                # Mock refresh for Databases collection
                            } -PassThru -Force
                        } -PassThru -Force

                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObjectOptimized -DatabaseName 'AdventureWorks' -Name 'TestRole' -Refresh -ExcludeUsers -ExcludeApplicationRoles

                    $result | Should-BeTrue
                    $script:usersRefreshed | Should-BeFalse
                    $script:rolesRefreshed | Should-BeTrue
                    $script:appRolesRefreshed | Should-BeFalse
                }
            }
        }

        Context 'When the specified principal is a application role' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                    return @{
                                        'Zebes\SamusAran' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                    return @{
                                        'MyAppRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                    return @{
                                        'db_datareader'   = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                        'UserDefinedRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'MyAppRole'

                $result | Should-BeTrue
            }

            Context 'When application roles are excluded from evaluation' {
                It 'Should return $false' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'MyAppRole' -ExcludeApplicationRoles

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the specified principal is a user defined role' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                    return @{
                                        'Zebes\SamusAran' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                    return @{
                                        'MyAppRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                    return @{
                                        'db_datareader'   = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                        'UserDefinedRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UserDefinedRole'

                $result | Should-BeTrue
            }

            Context 'When roles are excluded from evaluation' {
                It 'Should return $false' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UserDefinedRole' -ExcludeRoles

                    $result | Should-BeFalse
                }
            }

            Context 'When fixed roles are excluded from evaluation' {
                BeforeAll {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                            return @{
                                'AdventureWorks' = New-Object -TypeName Object |
                                    Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                        return @{
                                            'Zebes\SamusAran' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                        return @{
                                            'MyAppRole' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                        return @{
                                            'db_datareader'   = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                            'UserDefinedRole' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                        }
                                    } -PassThru -Force
                            }
                        } -PassThru -Force
                }

                It 'Should return $true' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UserDefinedRole' -ExcludeFixedRoles

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When the specified principal is a fixed role' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                    return @{
                                        'Zebes\SamusAran' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                    return @{
                                        'MyAppRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                    return @{
                                        'db_datareader'   = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                        'UserDefinedRole' = New-Object -TypeName Object |
                                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                            Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'db_datareader'

                $result | Should-BeTrue
            }

            Context 'When roles are excluded from evaluation' {
                It 'Should return $false' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'db_datareader' -ExcludeRoles

                    $result | Should-BeFalse
                }
            }

            Context 'When fixed roles are excluded from evaluation' {
                BeforeAll {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                            return @{
                                'AdventureWorks' = New-Object -TypeName Object |
                                    Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Users' -Value {
                                        return @{
                                            'Zebes\SamusAran' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Zebes\SamusAran' -PassThru -Force
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'ApplicationRoles' -Value {
                                        return @{
                                            'MyAppRole' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyAppRole' -PassThru -Force
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                                        return @{
                                            'db_datareader'   = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'db_datareader' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -PassThru -Force

                                            'UserDefinedRole' = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'UserDefinedRole' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -PassThru -Force
                                        }
                                    } -PassThru -Force
                            }
                        } -PassThru -Force
                }

                It 'Should return $false' {
                    $result = Test-SqlDscIsDatabasePrincipal -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'db_datareader' -ExcludeFixedRoles

                    $result | Should-BeFalse
                }
            }
        }
    }
}
