<#
    .SYNOPSIS
        Unit tests for Set-SqlDscDatabaseDefaultFileGroup.

    .DESCRIPTION
        Unit tests for Set-SqlDscDatabaseDefaultFileGroup.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscDatabaseDefaultFileGroup' -Tag 'Public' {
    BeforeDiscovery {
        $postWriteRefreshTargets = @(
            @{ Target = 'filegroups'; RefreshFailure = 'FileGroups' }
            @{ Target = 'database'; RefreshFailure = 'Database' }
        )
    }

    Context 'When the <Target> refresh fails after a successful write' -ForEach $postWriteRefreshTargets {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockDatabase, $mockNextDatabase)

            foreach ($database in $mockDatabases)
            {
                $fileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($database, 'ArchiveData')
                $database.FileGroups.Add($fileGroup)
            }

            if ($RefreshFailure -eq 'FileGroups')
            {
                $fileGroups = $mockDatabase.FileGroups
                Add-Member -InputObject $fileGroups -NotePropertyName RefreshCalls -NotePropertyValue 0
                Add-Member -InputObject $fileGroups -MemberType ScriptMethod -Name Refresh -Force -Value {
                    $this.RefreshCalls++

                    if ($this.RefreshCalls -eq 3)
                    {
                        throw [System.InvalidOperationException]::new('Refresh failed')
                    }
                }
            }
            else
            {
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                    throw [System.InvalidOperationException]::new('Refresh failed')
                }
            }
        }

        It 'Should report the failure, suppress stale output and process the next database by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockDatabases | Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'ArchiveData' -Force -PassThru
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockNextDatabase
            $result.Continued | Should-BeTrue
            $mockDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockNextDatabase.SetDefaultFileGroupCalls | Should-Be 1
        }

        It 'Should let a guarded caller catch the failure without stale output or a second write' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockDatabases | Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'ArchiveData' -Force -PassThru -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockNextDatabase.SetDefaultFileGroupCalls | Should-Be 0
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObjectSet'
                ExpectedParameters = '-ServerObject <Server> -Name <string> -DefaultFileGroup <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'ServerObjectSetFileStream'
                ExpectedParameters = '-ServerObject <Server> -Name <string> -DefaultFileStreamFileGroup <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSet'
                ExpectedParameters = '-DatabaseObject <Database> -DefaultFileGroup <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSetFileStream'
                ExpectedParameters = '-DatabaseObject <Database> -DefaultFileStreamFileGroup <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFileGroup').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    BeforeDiscovery {
        $fileGroupCases = @(
            @{
                ParameterName = 'DefaultFileGroup'
                GroupName = 'UserData'
                GroupType = 'RowsFileGroup'
                OtherType = 'FileStreamDataFileGroup'
                SetterCalls = 'SetDefaultFileGroupCalls'
                OtherSetterCalls = 'SetDefaultFileStreamFileGroupCalls'
            }
            @{
                ParameterName = 'DefaultFileStreamFileGroup'
                GroupName = 'FileStreamData'
                GroupType = 'FileStreamDataFileGroup'
                OtherType = 'RowsFileGroup'
                SetterCalls = 'SetDefaultFileStreamFileGroupCalls'
                OtherSetterCalls = 'SetDefaultFileGroupCalls'
            }
        )
    }

    Context 'When setting <ParameterName>' -ForEach $fileGroupCases {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.InstanceName = 'TestInstance'
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'TestDatabase')
            $mockServer.Databases.Add($mockDatabase)
            $mockFileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, $GroupName)
            $mockFileGroup.FileGroupType = $GroupType
            $mockDatabase.FileGroups.Add($mockFileGroup)

            $parameters = @{
                Force = $true
            }

            $parameters[$ParameterName] = $GroupName
        }

        It 'Should set the named filegroup on the server without returning output' {
            $result = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name $mockDatabase.Name @parameters

            $result | Should-BeNull
            $mockDatabase.$ParameterName | Should-Be $GroupName
            $mockDatabase.$SetterCalls | Should-Be 1
            $mockDatabase.$OtherSetterCalls | Should-Be 0
            $mockServer.Databases.RefreshCalls | Should-Be 0
        }

        It 'Should refresh the server databases and return the database with PassThru' {
            $result = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name $mockDatabase.Name -Refresh -PassThru @parameters

            $mockServer.Databases.RefreshCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 3
            $result | Should-BeSame $mockDatabase
            $result.$ParameterName | Should-Be $GroupName
            $result.$SetterCalls | Should-Be 1
        }

        Context 'When another connection changes the default after lookup' {
            It 'Should restore the requested filegroup after confirmation' {
                $mockFileGroup.IsDefault = $true
                $otherGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'OtherGroup')
                $otherGroup.FileGroupType = $GroupType
                $mockDatabase.FileGroups.Add($otherGroup)
                $mockDatabase.FileGroups.DefaultAfterFirstRefresh = $otherGroup

                $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name $mockDatabase.Name -Refresh @parameters

                $mockDatabase.$SetterCalls | Should-Be 1
                $mockDatabase.$ParameterName | Should-Be $GroupName
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }

        It 'Should set the named filegroup on a database object' {
            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters

            $mockDatabase.$ParameterName | Should-Be $GroupName
            $mockDatabase.$SetterCalls | Should-Be 1
            $mockDatabase.$OtherSetterCalls | Should-Be 0
        }

        It 'Should return the database object from the pipeline with PassThru' {
            $result = $mockDatabase | Set-SqlDscDatabaseDefaultFileGroup -PassThru @parameters

            $result | Should-BeSame $mockDatabase
            $result.$ParameterName | Should-Be $GroupName
            $result.$SetterCalls | Should-Be 1
            $result.FileGroups.RefreshChildObjectsCalls | Should-Be 3
        }

        It 'Should skip the setter for a matching default even if the database property is null' {
            $mockDatabase.$ParameterName = $null
            $mockFileGroup.IsDefault = $true

            $result = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase -PassThru @parameters

            $result | Should-BeSame $mockDatabase
            $mockDatabase.$SetterCalls | Should-Be 0
            $mockDatabase.$OtherSetterCalls | Should-Be 0
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 2
        }

        It 'Should skip the setter for a matching database and filegroup' {
            $mockDatabase.$ParameterName = $GroupName
            $mockFileGroup.IsDefault = $true

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters

            $mockDatabase.$SetterCalls | Should-Be 0
            $mockDatabase.$OtherSetterCalls | Should-Be 0
        }

        It 'Should change a non-default filegroup despite a stale database property' {
            $mockDatabase.$ParameterName = $GroupName

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters

            $mockDatabase.$SetterCalls | Should-Be 1
        }

        It 'Should reject a filegroup of the wrong type before calling either setter' {
            $mockFileGroup.FileGroupType = $OtherType
            $message = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFileGroup_WrongType }

            $null = { Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters } |
                Should-Throw -ExceptionMessage ($message -f $GroupName, $mockDatabase.Name, $GroupType)
            $mockDatabase.$SetterCalls | Should-Be 0
            $mockDatabase.$OtherSetterCalls | Should-Be 0
        }

        It 'Should report a missing filegroup without calling either setter' {
            $mockDatabase.FileGroups.Clear()
            $message = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFileGroup_NotFound }

            $null = { Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters } |
                Should-Throw -ExceptionMessage ($message -f $GroupName, $mockDatabase.Name)
            $mockDatabase.$SetterCalls | Should-Be 0
            $mockDatabase.$OtherSetterCalls | Should-Be 0
        }

        Context 'When previewing a valid filegroup' {
            It 'Should validate the target without writing or returning a database' {
                $result = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase -WhatIf -PassThru @parameters

                $result | Should-BeNull
                $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }

        Context 'When previewing a missing filegroup' {
            It 'Should report the missing filegroup without calling either setter' {
                $mockDatabase.FileGroups.Clear()

                $failure = { Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase -WhatIf @parameters } |
                    Should-Throw

                $failure.FullyQualifiedErrorId | Should-Be 'SSDDFG0010,Set-SqlDscDatabaseDefaultFileGroup'
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }

        Context 'When previewing a filegroup of the wrong type' {
            It 'Should report the type mismatch without calling either setter' {
                $mockFileGroup.FileGroupType = $OtherType

                $failure = {
                    Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name $mockDatabase.Name -Refresh -WhatIf @parameters
                } | Should-Throw

                $failure.FullyQualifiedErrorId | Should-Be 'SSDDFG0009,Set-SqlDscDatabaseDefaultFileGroup'
                $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }

        It 'Should report the setter failure and preserve the original exception' {
            $mockFileGroup.Name = 'ThrowException'
            $parameters[$ParameterName] = $mockFileGroup.Name
            $messages = InModuleScope -ScriptBlock { $script:localizedData }
            $message = $messages["DatabaseDefaultFileGroup_SetFailed_$ParameterName"]

            $failure = { Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase @parameters } |
                Should-Throw -ExceptionMessage ($message -f $mockDatabase.Name, $mockFileGroup.Name)
            $failure.Exception.InnerException | Should-BeTruthy
            $mockDatabase.$SetterCalls | Should-Be 1
        }

        Context 'When the named database is missing' {
            BeforeAll {
                $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'MissingDatabase'
            }

            It 'Should stop without a result and let the default caller continue' {
                $result = Invoke-DefaultErrorAction -ScriptBlock {
                    Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name 'MissingDatabase' -PassThru @parameters
                }

                $result.Errors.Count | Should-Be 1
                $result.Errors[0].FullyQualifiedErrorId | Should-Be 'GSDD0001,Set-SqlDscDatabaseDefaultFileGroup'
                $result.Errors[0].Exception.Message | Should-Be $expectedMessage
                $result.Errors[0].TargetObject | Should-Be 'MissingDatabase'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeTrue
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }

            It 'Should let a guarded caller catch the missing database error' {
                $result = Invoke-GuardedErrorAction -ScriptBlock {
                    Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name 'MissingDatabase' -PassThru @parameters -ErrorAction 'Stop'
                }

                $result.Error.FullyQualifiedErrorId | Should-Be 'GSDD0001,Set-SqlDscDatabaseDefaultFileGroup'
                $result.Error.Exception.Message | Should-Be $expectedMessage
                $result.Error.TargetObject | Should-Be 'MissingDatabase'
                $result.Output.Count | Should-Be 0
                $result.Continued | Should-BeFalse
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }
    }
}
