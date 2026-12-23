<#
    .SYNOPSIS
        Unit tests for Set-SqlDscDatabaseDefaultFullTextCatalog.

    .DESCRIPTION
        Unit tests for Set-SqlDscDatabaseDefaultFullTextCatalog.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscDatabaseDefaultFullTextCatalog' -Tag 'Public' {
    Context 'When setting the default full-text catalog' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.InstanceName = 'TestInstance'
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'TestDatabase')
            $mockServer.Databases.Add($mockDatabase)

            foreach ($catalogName in @('OldCatalog', 'MyCatalog', 'ThrowException'))
            {
                $mockCatalog = [Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockDatabase, $catalogName)
                $mockDatabase.FullTextCatalogs.Add($mockCatalog)
            }

            $mockDatabase.FullTextCatalogs.StoredDefault = 'OldCatalog'
            $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault = $true
            $mockDatabase.DefaultFullTextCatalog = ''
            $serverParameters = @{
                ServerObject = $mockServer
                Name         = 'TestDatabase'
                CatalogName  = 'MyCatalog'
                Force        = $true
            }
        }

        Context 'When the default changes without Refresh or PassThru' {
            It 'Should refresh both catalog flags without returning a database' {
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters

                $result | Should-BeNull
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
                $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
                $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
                $mockServer.Databases.RefreshCalls | Should-Be 0
            }
        }

        Context 'When PassThru is specified without Refresh' {
            It 'Should return the updated catalog flags without refreshing the server databases' {
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -PassThru

                $result | Should-BeSame $mockDatabase
                $mockServer.Databases.RefreshCalls | Should-Be 0
                $result.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
                $result.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
                $result.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
            }
        }

        Context 'When the server lookup uses Refresh and PassThru' {
            It 'Should refresh the server databases and return the updated database' {
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -Refresh -PassThru

                $mockServer.Databases.RefreshCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
                $result | Should-BeSame $mockDatabase
                $result.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
                $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
            }
        }

        Context 'When the database has no default' {
            It 'Should set the first default on a database object' {
                $mockDatabase.FullTextCatalogs.StoredDefault = $null
                $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault = $false

                $null = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -Force

                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
            }
        }

        Context 'When the requested catalog is already the default' {
            It 'Should skip the write if the database property is empty and the catalog is already the default' {
                $mockDatabase.FullTextCatalogs.StoredDefault = 'MyCatalog'
                $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault = $true
                $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault = $false

                $result = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -PassThru -Force

                $result | Should-BeSame $mockDatabase
                $result.SetDefaultFullTextCatalogCalls | Should-Be 0
                $result.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 2
                $result.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
                $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
            }
        }

        Context 'When the cached default is stale and Refresh is omitted' {
            It 'Should refresh the cached flag before deciding whether to write' {
                $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault = $true

                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -PassThru

                $result.SetDefaultFullTextCatalogCalls | Should-Be 1
                $result.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
            }
        }

        Context 'When the supplied database object has a stale default' {
            It 'Should ignore a stale matching database property and cached catalog flag' {
                $mockDatabase.DefaultFullTextCatalog = 'MyCatalog'
                $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault = $true

                $result = $mockDatabase | Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -PassThru -Force

                $result | Should-BeSame $mockDatabase
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
            }
        }

        Context 'When another connection changes the default after lookup' {
            It 'Should restore the requested catalog after a change between lookup and approval' {
                $mockDatabase.FullTextCatalogs.StoredDefault = 'MyCatalog'
                $mockDatabase.FullTextCatalogs.StoredDefaultAfterFirstRefresh = 'OldCatalog'

                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -Refresh -PassThru

                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
            }
        }

        Context 'When the pipeline contains multiple databases' {
            It 'Should process each database in the pipeline' {
                $mockSecond = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'OtherDatabase')
                $mockSecond.FullTextCatalogs.Add([Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockSecond, 'MyCatalog'))

                $result = @($mockDatabase, $mockSecond) |
                    Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -PassThru -Force

                $result | Should-BeCollection -Count 2
                $result[0] | Should-BeSame $mockDatabase
                $result[1] | Should-BeSame $mockSecond
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockSecond.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
                $mockSecond.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 3
            }
        }

        Context 'When WhatIf is specified for a database object' {
            It 'Should leave the database unchanged with WhatIf' {
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -WhatIf -PassThru -Force

                $result | Should-BeNull
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'OldCatalog'
            }
        }

        Context 'When previewing a missing catalog' {
            It 'Should report the missing catalog without calling the setter' {
                $failure = {
                    Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'Missing' -WhatIf -PassThru -Force
                } | Should-Throw

                $failure.FullyQualifiedErrorId | Should-Be 'SSDDF0005,Set-SqlDscDatabaseDefaultFullTextCatalog'
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'OldCatalog'
            }
        }

        Context 'When WhatIf is specified with Refresh' {
            It 'Should only refresh during the initial lookup with WhatIf and Refresh' {
                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -Refresh -WhatIf

                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }
        }

        Context 'When the catalog read fails after approval' {
            It 'Should stop before writing if the required catalog read fails' {
                $mockDatabase.FullTextCatalogs.FailOnRefreshCall = 2

                $failure = { Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -Refresh } |
                    Should-Throw

                $failure.Exception.GetBaseException().Message | Should-Be 'Catalog refresh failed.'
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }
        }

        Context 'When the catalog does not exist' {
            It 'Should report a missing catalog without calling the setter' {
                $expected = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFullTextCatalog_NotFound }

                $null = { Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'Missing' -Force } |
                    Should-Throw -ExceptionMessage ($expected -f 'Missing', 'TestDatabase')

                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }
        }

        Context 'When the write fails' {
            It 'Should report a failed write' {
                $expected = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFullTextCatalog_SetFailed }

                $null = { Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'ThrowException' -Force } |
                    Should-Throw -ExceptionMessage ($expected -f 'TestDatabase', 'ThrowException')

                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'OldCatalog'
            }
        }

        Context 'When the refresh fails after a successful write' {
            BeforeEach {
                $mockDatabase.FullTextCatalogs.FailOnRefreshCall = 3
                $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'NextDatabase')
                $mockCatalog = [Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockNextDatabase, 'MyCatalog')
                $mockNextDatabase.FullTextCatalogs.Add($mockCatalog)
                $mockDatabases = @($mockDatabase, $mockNextDatabase)
                $expectedMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.DatabaseDefaultFullTextCatalog_RefreshAfterSetFailed
                }
            }

            It 'Should report the completed write and return only the next database by default' {
                $result = Invoke-DefaultErrorAction -ScriptBlock {
                    $mockDatabases | Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -Force -PassThru
                }

                $result.Errors.Count | Should-Be 1
                $result.Errors[0].FullyQualifiedErrorId | Should-Be 'SSDDF0006,Set-SqlDscDatabaseDefaultFullTextCatalog'
                $result.Errors[0].CategoryInfo.Category | Should-Be 'ReadError'
                $result.Errors[0].Exception.Message | Should-Be ($expectedMessage -f 'TestDatabase', 'MyCatalog')
                $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Catalog refresh failed.'
                $result.Output.Count | Should-Be 1
                $result.Output[0] | Should-BeSame $mockNextDatabase
                $result.Continued | Should-BeTrue
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $mockNextDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            }

            It 'Should let a guarded caller catch the catalog refresh error without stale output' {
                $result = Invoke-GuardedErrorAction -ScriptBlock {
                    $mockDatabases | Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -Force -PassThru -ErrorAction 'Stop'
                }

                $result.Error.FullyQualifiedErrorId | Should-Be 'SSDDF0006,Set-SqlDscDatabaseDefaultFullTextCatalog'
                $result.Error.CategoryInfo.Category | Should-Be 'ReadError'
                $result.Error.Exception.Message | Should-Be ($expectedMessage -f 'TestDatabase', 'MyCatalog')
                $result.Error.Exception.GetBaseException().Message | Should-Be 'Catalog refresh failed.'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeFalse
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
                $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
                $mockNextDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }
        }

        Context 'When the database does not exist' {
            BeforeAll {
                $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'MissingDatabase'
            }

            It 'Should stop without a result and let the default caller continue' {
                $serverParameters.Name = 'MissingDatabase'
                $result = Invoke-DefaultErrorAction -ScriptBlock {
                    Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -PassThru
                }

                $result.Errors.Count | Should-Be 1
                $result.Errors[0].FullyQualifiedErrorId | Should-Be 'GSDD0001,Set-SqlDscDatabaseDefaultFullTextCatalog'
                $result.Errors[0].Exception.Message | Should-Be $expectedMessage
                $result.Errors[0].TargetObject | Should-Be 'MissingDatabase'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeTrue
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }

            It 'Should let a guarded caller catch the missing database error' {
                $serverParameters.Name = 'MissingDatabase'

                $result = Invoke-GuardedErrorAction -ScriptBlock {
                    Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -PassThru -ErrorAction 'Stop'
                }

                $result.Error.FullyQualifiedErrorId | Should-Be 'GSDD0001,Set-SqlDscDatabaseDefaultFullTextCatalog'
                $result.Error.Exception.Message | Should-Be $expectedMessage
                $result.Error.TargetObject | Should-Be 'MissingDatabase'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeFalse
                $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            }
        }
    }

    BeforeDiscovery {
        $parameterSetCases = @(
            @{
                ExpectedParameterSetName = 'ServerObjectSet'
                ExpectedParameters = '-ServerObject <Server> -Name <string> -CatalogName <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSet'
                ExpectedParameters = '-DatabaseObject <Database> -CatalogName <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        )
    }

    Context 'When validating parameters' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach $parameterSetCases {
            $result = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have CatalogName as a mandatory parameter' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $catalogNameParam = $command.Parameters['CatalogName']

            $catalogNameParam | Should-BeTruthy
            $catalogNameParam.ParameterType.Name | Should-Be 'String'

            # Check if parameter is mandatory in at least one parameter set
            $mandatoryInAnySets = $catalogNameParam.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.Mandatory }

            $mandatoryInAnySets | Should-BeTruthy
        }

        It 'Should support ShouldProcess (WhatIf and Confirm)' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'WhatIf'
            $command.Parameters.Keys | Should-ContainCollection 'Confirm'
        }

        It 'Should have Force parameter to bypass confirmation' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'Force'
        }

        It 'Should have PassThru parameter to return the database object' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'PassThru'
        }

        It 'Should have ServerObject as a mandatory parameter in ServerObjectSet' {
            $param = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').Parameters['ServerObject']
            ($param.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'ServerObjectSet' }).Mandatory | Should-BeTrue
        }

        It 'Should have DatabaseObject as a mandatory parameter in DatabaseObjectSet' {
            $param = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').Parameters['DatabaseObject']
            ($param.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'DatabaseObjectSet' }).Mandatory | Should-BeTrue
        }
    }
}
