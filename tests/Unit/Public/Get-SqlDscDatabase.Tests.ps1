[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabase' -Tag 'Public' {
    Context 'When the Databases collection cannot refresh' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockHealthyDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockHealthyServer, 'Sales')
            $mockServer.Databases.Add($mockCachedDatabase)
            $mockFirstServer.Databases.Add($mockFirstDatabase)
            $mockHealthyServer.Databases.Add($mockHealthyDatabase)

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            $mockServers = @($mockFirstServer, $mockServer, $mockHealthyServer)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Get-SqlDscDatabase -Name 'Sales' -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockHealthyDatabase
            $mockFirstDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockCachedDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockHealthyDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Get-SqlDscDatabase -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockFirstDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockCachedDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockHealthyDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should return the cached database on an ordinary read' {
            $result = Get-SqlDscDatabase -ServerObject $mockServer -Name 'Sales'

            $result | Should-BeSame $mockCachedDatabase
        }
    }

    BeforeEach {
        $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockServerObject.InstanceName = 'TestInstance'
        $mockMaster = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'master')
        $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'TestDatabase')
        $mockServerObject.Databases.Add($mockMaster)
        $mockServerObject.Databases.Add($mockDatabase)
    }

    Context 'When getting all databases' {
        It 'Should return all databases without refreshing filegroups or full-text catalogs by default' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject

            $result | Should-BeCollection -Count 2
            $result[0].Name | Should-Be 'master'
            $result[1].Name | Should-Be 'TestDatabase'
            $mockServerObject.Databases.RefreshCalls | Should-Be 0
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should refresh filegroups and full-text catalogs for each accessible database' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh

            $result | Should-BeCollection -Count 2
            $mockServerObject.Databases.RefreshCalls | Should-Be 1
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should return inaccessible databases without querying their filegroups or full-text catalogs' {
            $mockDatabase.IsAccessible = $false

            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh

            $result | Should-BeCollection -Count 2
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }
    }

    Context 'When getting a specific database' {
        It 'Should refresh filegroups and full-text catalogs only for the requested database' {
            $result = $mockServerObject | Get-SqlDscDatabase -Name 'TestDatabase' -Refresh

            $result | Should-BeSame $mockDatabase
            $mockServerObject.Databases.RefreshCalls | Should-Be 1
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should skip filegroups and full-text catalogs for an inaccessible database' {
            $mockDatabase.IsAccessible = $false

            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh

            $result | Should-BeSame $mockDatabase
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should return the named database without refreshing filegroups or full-text catalogs by default' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'master'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'master'
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should report a missing database' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }
            $expectedMessage = $expectedMessage -f 'NonExistentDatabase'

            $null = { Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage $expectedMessage -FullyQualifiedErrorId 'GSDD0001,Get-SqlDscDatabase'
        }

        It 'Should return no result for a missing database with SilentlyContinue' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -Refresh -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }
    }

    Context 'When a server database lookup fails' {
        It 'Should report collection and indexer failures and only return the database from the available server' {
            $mockIndexerError = [System.InvalidOperationException]::new('Named lookup failed')
            $mockGetterError = [System.InvalidOperationException]::new('Collection getter failed')
            $mockFailedLookupServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFailedLookupServer, 'TestDatabase')
            $mockFailedLookupServer.Databases.Add($mockCachedDatabase)
            $mockFailedLookupServer.Databases.MockNamedLookupException = $mockIndexerError

            $mockFailedReadServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockUnavailableCollection = $mockFailedReadServer.Databases
            $mockFailedReadServer.MockDatabasesException = $mockGetterError
            $mockServers = @($mockFailedReadServer, $mockFailedLookupServer, $mockServerObject)

            $mockResult = @($mockServers | Get-SqlDscDatabase -Name 'TestDatabase' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException() | Should-BeSame $mockGetterError
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException() | Should-BeSame $mockIndexerError
            $mockResult[2] | Should-BeSame $mockDatabase
            $mockUnavailableCollection.NamedLookupCalls | Should-Be 0
            $mockFailedLookupServer.Databases.NamedLookupCalls | Should-Be 1
            $mockServerObject.Databases.NamedLookupCalls | Should-Be 1
        }

        It 'Should report the failed lookup without refreshing or returning the cached database' {
            $lookupException = [System.InvalidOperationException]::new('Named lookup failed')
            $mockServerObject.Databases.MockNamedLookupException = $lookupException
            $parameters = @{
                ServerObject = $mockServerObject
                Name         = 'TestDatabase'
                Refresh      = $true
                ErrorAction  = 'Continue'
            }

            $mockResult = @(Get-SqlDscDatabase @parameters 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException() | Should-BeSame $lookupException
            $mockServerObject.Databases.RefreshCalls | Should-Be 1
            $mockServerObject.Databases.NamedLookupCalls | Should-Be 1
            $mockDatabase.IsAccessibleCalls | Should-Be 0
        }
    }

    Context 'When a database accessibility check fails' {
        BeforeEach {
            $mockThirdDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'Archive')
            $mockServerObject.Databases.Add($mockThirdDatabase)
            $mockDatabase.MockIsAccessibleException = [System.InvalidOperationException]::new('Accessibility check failed')
        }

        It 'Should return only the first and third databases with ErrorAction Continue' {
            $mockResult = @(Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException() | Should-BeSame $mockDatabase.MockIsAccessibleException
            $mockResult[1] | Should-BeSame $mockMaster
            $mockResult[2] | Should-BeSame $mockThirdDatabase
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.IsAccessibleCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.IsAccessibleCalls | Should-Be 1
            $mockThirdDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should skip the third database and return no partial list with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException() | Should-BeSame $mockDatabase.MockIsAccessibleException
            $mockResult.Count | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.IsAccessibleCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.IsAccessibleCalls | Should-Be 0
            $mockThirdDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }
    }

    BeforeDiscovery {
        $databaseRefreshTargets = @(
            @{ Target = 'database'; RefreshObject = 'Database' }
            @{ Target = 'filegroups'; RefreshObject = 'FileGroups' }
        )
    }

    Context 'When a required <Target> refresh fails' -ForEach $databaseRefreshTargets {
        BeforeEach {
            $mockThirdDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'Archive')
            $mockServerObject.Databases.Add($mockThirdDatabase)
            $mockRefreshObject = $mockDatabase
            if ($RefreshObject -eq 'FileGroups')
            {
                $mockRefreshObject = $mockDatabase.FileGroups
            }

            Add-Member -InputObject $mockRefreshObject -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should return only the first and third databases with ErrorAction Continue' {
            $mockResult = @(Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[1] | Should-BeSame $mockMaster
            $mockResult[2] | Should-BeSame $mockThirdDatabase
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should skip the third database and return no partial list with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }
    }

    Context 'When reading the filegroup collection fails' {
        BeforeEach {
            $mockThirdDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'Archive')
            $mockServerObject.Databases.Add($mockThirdDatabase)
            $mockFileGroups = $mockDatabase.FileGroups
            $mockDatabase.MockFileGroupsException = [System.InvalidOperationException]::new('Filegroup lookup failed')
        }

        It 'Should return only the first and third databases with ErrorAction Continue' {
            $mockResult = @(Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be $mockDatabase.MockFileGroupsException.Message
            $mockResult[1] | Should-BeSame $mockMaster
            $mockResult[2] | Should-BeSame $mockThirdDatabase
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockFileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should skip the third database and return no partial list with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be $mockDatabase.MockFileGroupsException.Message
            $mockResult.Count | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockFileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockThirdDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }
    }

    Context 'When the full-text catalog refresh fails' {
        Context 'When getting a named database' {
            BeforeDiscovery {
                $catalogRefreshFailures = @(
                    @{
                        ExceptionType    = 'InvalidOperationException'
                        RefreshException = [System.InvalidOperationException]::new('Catalog refresh failed.')
                    }
                    @{
                        ExceptionType    = 'FailedOperationException'
                        RefreshException = [Microsoft.SqlServer.Management.Smo.FailedOperationException]::new(
                            'SMO refresh failed.',
                            [Microsoft.SqlServer.Management.Smo.SmoException]::new('Catalog refresh failed.')
                        )
                    }
                )
            }

            It 'Should warn and return the database for <ExceptionType> with ErrorAction Stop' -ForEach $catalogRefreshFailures {
                $mockDatabase.FullTextCatalogs.FailOnRefreshCall = 1
                $mockDatabase.FullTextCatalogs.RefreshException = $RefreshException
                $expected = InModuleScope -ScriptBlock { $script:localizedData.Database_FullTextCatalogRefreshFailed }
                $parameters = @{
                    ServerObject    = $mockServerObject
                    Name            = 'TestDatabase'
                    Refresh         = $true
                    ErrorAction     = 'Stop'
                    WarningVariable = 'catalogWarnings'
                    WarningAction   = 'SilentlyContinue'
                }

                $result = Get-SqlDscDatabase @parameters

                $result | Should-BeSame $mockDatabase
                $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
                $catalogWarnings.Count | Should-Be 1
                $catalogWarnings[0].Message | Should-Be ($expected -f 'TestDatabase', 'Catalog refresh failed.')
            }
        }

        Context 'When getting all databases' {
            It 'Should continue refreshing the remaining databases' {
                $mockMaster.FullTextCatalogs.FailOnRefreshCall = 1

                $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop' -WarningAction 'SilentlyContinue'

                $result | Should-BeCollection -Count 2
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            }
        }
    }

    Context 'When validating parameters' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscDatabase').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscDatabase'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <String>] [-Refresh] [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscDatabase'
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscDatabase').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database[]')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
