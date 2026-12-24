[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabasePermission' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscDatabasePermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscDatabasePermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-DatabaseName] <string> [-Name] <string> [-Refresh] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscDatabasePermission'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServerObject')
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscDatabasePermission').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When Test-SqlDscIsDatabasePrincipal fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockServer.Databases.Add($mockDatabase)
            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscDatabasePermission -ServerObject $mockServer -Name 'Sales' -DatabaseName 'Sales' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the database collection read fails' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should propagate the lookup failure before checking the principal' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCollection = $mockServer.Databases
            $mockServer.MockDatabasesException = [System.InvalidOperationException]::new('Database collection read failed')

            $failure = { Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Inventory' -Name 'Sales' -ErrorAction 'Stop' } |
                Should-Throw

            $failure.Exception.GetBaseException() | Should-BeSame $mockServer.MockDatabasesException
            $mockCollection.NamedLookupCalls | Should-Be 0
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }
    }

    Context 'When no databases exist' {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.DatabasePermission_MissingDatabase
                }
            }

            It 'Should throw the correct error' {
                $failure = { Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'MissingDatabase')

                $failure.Exception.GetType().Name | Should-Be 'SqlDatabaseNotFoundException'
                $failure.FullyQualifiedErrorId | Should-Be 'GSDDP0002,Get-SqlDscDatabasePermission'
                $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
                $failure.TargetObject | Should-Be 'MissingDatabase'
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When the specified database does not exist among existing database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'AdventureWorks' -PassThru -Force
                        }
                    } -PassThru -Force
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.DatabasePermission_MissingDatabase
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'MissingDatabase')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'MissingDatabase' -Name 'KnownUser' -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When the database principal does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'AdventureWorks' -PassThru -Force
                        }
                    } -PassThru -Force

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $false
            }
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.DatabasePermission_MissingPrincipal
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UnknownUser' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'UnknownUser', 'AdventureWorks')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'UnknownUser' -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When the database principal exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                            Add-Member -MemberType 'ScriptMethod' -Name 'EnumDatabasePermissions' -Value {
                                param
                                (
                                    [Parameter()]
                                    [System.String]
                                    $SqlServerLogin
                                )

                                $mockEnumDatabasePermissions = [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] @()

                                $mockEnumDatabasePermissions += [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                                    PermissionType  =  [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                                        Connect = $true
                                    }
                                    PermissionState = 'Grant'
                                    Grantee         = 'Zebes\SamusAran'
                                    GrantorType     = 'User'
                                    ObjectClass     = 'DatabaseName'
                                    ObjectName      = 'AdventureWork'
                                }

                                $mockEnumDatabasePermissions += [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                                    PermissionType  =  [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                                        Update = $true
                                    }
                                    PermissionState = 'Grant'
                                    Grantee         = 'Zebes\SamusAran'
                                    GrantorType     = 'User'
                                    ObjectClass     = 'DatabaseName'
                                    ObjectName      = 'AdventureWork'
                                }

                                return $mockEnumDatabasePermissions
                            } -PassThru -Force
                    }
                } -PassThru -Force

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $true
            }
        }

        It 'Should return the correct values' {
            $mockResult = Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 2

            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.Connect | Should-BeTrue
            $mockResult[0].PermissionType.Update | Should-BeFalse

            $mockResult[1].PermissionState | Should-Be 'Grant'
            $mockResult[1].PermissionType.Connect | Should-BeFalse
            $mockResult[1].PermissionType.Update | Should-BeTrue
        }

        Context 'When passing ServerObject over the pipeline' {
            It 'Should return the correct values' {
                $mockResult = $mockServerObject | Get-SqlDscDatabasePermission -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 2

                $mockResult[0].PermissionState | Should-Be 'Grant'
                $mockResult[0].PermissionType.Connect | Should-BeTrue
                $mockResult[0].PermissionType.Update | Should-BeFalse

                $mockResult[1].PermissionState | Should-Be 'Grant'
                $mockResult[1].PermissionType.Connect | Should-BeFalse
                $mockResult[1].PermissionType.Update | Should-BeTrue
            }
        }

        Context 'When using the Refresh parameter' {
            It 'Should pass the Refresh parameter to Test-SqlDscIsDatabasePrincipal' {
                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                } -ParameterFilter { $Refresh -eq $true }

                $mockResult = Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -Refresh -ErrorAction 'Stop'

                Should-Invoke -CommandName Test-SqlDscIsDatabasePrincipal -Exactly -ParameterFilter { $Refresh -eq $true } -Scope It -Times 1
            }
        }
    }
}
