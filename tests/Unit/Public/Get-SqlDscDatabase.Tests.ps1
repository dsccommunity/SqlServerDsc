[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabase' -Tag 'Public' {
    Context 'When the Databases collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockHealthyDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockHealthyServer, 'Sales')
            $mockServer.Databases.Add($mockCachedDatabase)
            $mockHealthyServer.Databases.Add($mockHealthyDatabase)

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            $mockServers = @($mockServer, $mockHealthyServer)
        }

        It 'Should report the failure and only return the database from the next server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Get-SqlDscDatabase -Name 'Sales' -Refresh
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockHealthyDatabase
            $mockCachedDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockHealthyDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the refresh failure before any output' {
            $refreshError = $null
            $databaseOutput = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                $mockServers | Get-SqlDscDatabase -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $databaseOutput.Add($_) }
                $callerContinued = $true
            }
            catch [System.Management.Automation.MethodInvocationException]
            {
                $refreshError = $_
            }

            $refreshError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $databaseOutput.Count | Should-Be 0
            $callerContinued | Should-BeFalse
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
                Should-Throw -ExceptionMessage $expectedMessage
        }

        It 'Should return no result for a missing database with SilentlyContinue' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -Refresh -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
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
            $mockRefreshObject = $mockMaster
            if ($RefreshObject -eq 'FileGroups')
            {
                $mockRefreshObject = $mockMaster.FileGroups
            }

            Add-Member -InputObject $mockRefreshObject -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should report the failure and only return the next database by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockDatabase
            $result.Continued | Should-BeTrue
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should let a guarded caller catch the failure before refreshing the next database' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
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
        It 'Should have the correct parameters in parameter set __AllParameterSets' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [[-Name] <String>] [-Refresh] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have Refresh as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['Refresh']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }
}
