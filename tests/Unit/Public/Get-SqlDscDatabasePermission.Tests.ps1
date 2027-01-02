[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabasePermission' -Tag 'Public' {
    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Get-SqlDscDatabasePermission').ParameterSets.Count | Should-Be 2
    }

    It 'Should use AllPrincipals as the default parameter set' {
        (Get-Command -Name 'Get-SqlDscDatabasePermission').DefaultParameterSet | Should-Be 'AllPrincipals'
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscDatabasePermission'
            MockParameterSetName   = 'AllPrincipals'
            MockExpectedParameters = '[-ServerObject] <Server> [-DatabaseName] <string> [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-SqlDscDatabasePermission'
            MockParameterSetName   = 'ByName'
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
            MockParameterSetName           = 'AllPrincipals'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Get-SqlDscDatabasePermission'
            MockParameterSetName           = 'ByName'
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

    Context 'When Name is omitted' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsDatabasePrincipal
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockServer.Databases.Add($mockDatabase)
            $mockDatabase | Add-Member -NotePropertyMembers @{
                MockAssignments      = @()
                MockEnumerationCalls = 0
                MockReadException    = $null
            }
            $mockDatabase | Add-Member -MemberType 'ScriptMethod' -Name 'EnumDatabasePermissions' -Force -Value {
                $this.MockEnumerationCalls++

                if ($args.Count -ne 0)
                {
                    throw 'The database-wide read must use the parameterless overload.'
                }

                if ($null -ne $this.MockReadException)
                {
                    throw $this.MockReadException
                }

                return $this.MockAssignments
            }
        }

        It 'Should return all explicit assignments from one database-wide read' {
            $mockDatabase.MockAssignments = @(
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                    Grantee         = 'SalesUser'
                    PermissionState = 'Grant'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{ Connect = $true }
                }
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                    Grantee         = 'ReportsRole'
                    PermissionState = 'Deny'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{ Update = $true }
                }
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                    Grantee         = 'SalesUser'
                    PermissionState = 'GrantWithGrant'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{ Select = $true }
                }
            )

            $mockResult = @(Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Sales' -ErrorAction 'Stop')

            Should-BeCollection -Actual $mockResult -Expected $mockDatabase.MockAssignments
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            $mockDatabase.MockEnumerationCalls | Should-Be 1
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should use the database collection collation on each server in the pipeline' {
            $mockAssignment = [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                Grantee         = 'SalesUser'
                PermissionState = 'Grant'
                PermissionType  = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{ Connect = $true }
            }
            $mockDatabase.MockAssignments = @($mockAssignment)
            $mockWrongCase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'sales')
            $mockWrongCase | Add-Member -MemberType 'ScriptMethod' -Name 'EnumDatabasePermissions' -Force -Value {
                throw 'Case-sensitive lookup read the wrong database.'
            }
            $mockServer.Databases.Insert(0, $mockWrongCase)

            $mockInsensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockInsensitiveDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockInsensitiveServer, 'SALES')
            $mockInsensitiveDatabase | Add-Member -NotePropertyMembers @{
                MockAssignments = @(
                    [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                        Grantee         = 'ReportsRole'
                        PermissionState = 'Deny'
                        PermissionType  = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{ Update = $true }
                    }
                )
                MockEnumerationCalls = 0
                MockReadException    = $null
            }
            $mockInsensitiveDatabase | Add-Member -MemberType 'ScriptMethod' -Name 'EnumDatabasePermissions' -Force -Value $mockDatabase.PSObject.Methods['EnumDatabasePermissions'].Script
            $mockInsensitiveCollection = $mockInsensitiveServer.Databases
            $mockInsensitiveCollection.Add($mockInsensitiveDatabase)
            Add-Member -InputObject $mockInsensitiveCollection -NotePropertyName 'MockLookupCalls' -NotePropertyValue 0
            Add-Member -InputObject $mockInsensitiveCollection -MemberType 'ScriptMethod' -Name 'get_Item' -Force -Value {
                param ([System.String] $Name)

                $this.MockLookupCalls++

                foreach ($mockCatalog in $this)
                {
                    if ([System.StringComparer]::OrdinalIgnoreCase.Equals($mockCatalog.Name, $Name))
                    {
                        return $mockCatalog
                    }
                }
            }

            $mockResult = @($mockServer, $mockInsensitiveServer) | Get-SqlDscDatabasePermission -DatabaseName 'Sales' -ErrorAction 'Stop'

            $mockExpected = @($mockAssignment) + $mockInsensitiveDatabase.MockAssignments
            Should-BeCollection -Actual $mockResult -Expected $mockExpected
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            $mockInsensitiveCollection.MockLookupCalls | Should-Be 1
            $mockDatabase.MockEnumerationCalls | Should-Be 1
            $mockInsensitiveDatabase.MockEnumerationCalls | Should-Be 1
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should emit no records for a successful empty read' {
            $mockResult = @(Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Sales' -ErrorAction 'Stop')

            $mockResult | Should-BeCollection -Count 0
            $mockDatabase.MockEnumerationCalls | Should-Be 1
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should preserve the missing database error and skip enumeration' {
            $mockError = { Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Inventory' -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'GSDDP0002,Get-SqlDscDatabasePermission'

            $mockError.TargetObject | Should-Be 'Inventory'
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            $mockDatabase.MockEnumerationCalls | Should-Be 0
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should preserve the database lookup exception and skip enumeration' {
            $mockException = [System.InvalidOperationException]::new('Database lookup failed.')
            $mockServer.Databases.MockNamedLookupException = $mockException

            $mockError = { Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Sales' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockException
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            $mockDatabase.MockEnumerationCalls | Should-Be 0
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should preserve the enumeration exception and stop the pipeline' {
            $mockException = [System.InvalidOperationException]::new('Database permission enumeration failed.')
            $mockDatabase.MockReadException = $mockException
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $mockError = { @($mockServer, $mockNextServer) | Get-SqlDscDatabasePermission -DatabaseName 'Sales' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockException
            $mockDatabase.MockEnumerationCalls | Should-Be 1
            $mockNextServer.Databases.NamedLookupCalls | Should-Be 0
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }
    }

    Context 'When Name is explicitly invalid' {
        BeforeDiscovery {
            $mockInvalidNames = @(
                @{ MockInvalidName = $null; MockScenario = 'null' }
                @{ MockInvalidName = ''; MockScenario = 'empty' }
            )
        }

        It 'Should reject an invalid name (<MockScenario>) before reading the database' -ForEach $mockInvalidNames {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockServer.Databases.Add($mockDatabase)

            $null = { Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Sales' -Name $MockInvalidName } |
                Should-Throw -AllowNonTerminatingError

            $mockServer.Databases.NamedLookupCalls | Should-Be 0
        }
    }

    Context 'When a whitespace name is supplied' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $false
            }
        }

        It 'Should check the supplied name and preserve the missing principal error' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockServer.Databases.Add($mockDatabase)
            $mockName = ' '

            $null = { Get-SqlDscDatabasePermission -ServerObject $mockServer -DatabaseName 'Sales' -Name $mockName -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'GSDDP0001,Get-SqlDscDatabasePermission'

            Should-Invoke -CommandName Test-SqlDscIsDatabasePrincipal -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -ceq $mockName
            }
        }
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

        It 'Should return the permissions for a principal specified by position' {
            $mockResult = Get-SqlDscDatabasePermission $mockServerObject 'AdventureWorks' 'Zebes\SamusAran' -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 2

            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.Connect | Should-BeTrue
            $mockResult[0].PermissionType.Update | Should-BeFalse

            $mockResult[1].PermissionState | Should-Be 'Grant'
            $mockResult[1].PermissionType.Connect | Should-BeFalse
            $mockResult[1].PermissionType.Update | Should-BeTrue
            Should-Invoke -CommandName Test-SqlDscIsDatabasePrincipal -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'Zebes\SamusAran' -and $DatabaseName -eq 'AdventureWorks' -and $ExcludeFixedRoles -and -not $Refresh
            }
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
                $mockResult = Get-SqlDscDatabasePermission -ServerObject $mockServerObject -DatabaseName 'AdventureWorks' -Name 'Zebes\SamusAran' -Refresh -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 2
                Should-Invoke -CommandName Test-SqlDscIsDatabasePrincipal -Exactly -ParameterFilter { $Refresh -eq $true } -Scope It -Times 1
            }
        }
    }
}
