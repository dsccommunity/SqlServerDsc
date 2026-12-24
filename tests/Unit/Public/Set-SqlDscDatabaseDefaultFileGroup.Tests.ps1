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
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockFailedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockFirstDatabase, $mockFailedDatabase, $mockNextDatabase)

            foreach ($mockDatabase in $mockDatabases)
            {
                $mockFileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'ArchiveData')
                $mockDatabase.FileGroups.Add($mockFileGroup)
            }

            if ($RefreshFailure -eq 'FileGroups')
            {
                $mockFileGroups = $mockFailedDatabase.FileGroups
                Add-Member -InputObject $mockFileGroups -NotePropertyName RefreshCalls -NotePropertyValue 0
                Add-Member -InputObject $mockFileGroups -MemberType ScriptMethod -Name Refresh -Force -Value {
                    $this.RefreshCalls++

                    if ($this.RefreshCalls -eq 3)
                    {
                        throw [System.InvalidOperationException]::new('Refresh failed')
                    }
                }
            }
            else
            {
                Add-Member -InputObject $mockFailedDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                    throw [System.InvalidOperationException]::new('Refresh failed')
                }
            }
        }

        It 'Should return only the first and third databases after the second refresh fails' {
            $mockResult = @(
                $mockDatabases |
                    Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'ArchiveData' -Force -PassThru -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockNextDatabase
            $mockFirstDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockFailedDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockNextDatabase.SetDefaultFileGroupCalls | Should-Be 1
        }

        It 'Should skip the third write after the second refresh fails with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockDatabases |
                    Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'ArchiveData' -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockFirstDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockFailedDatabase.SetDefaultFileGroupCalls | Should-Be 1
            $mockNextDatabase.SetDefaultFileGroupCalls | Should-Be 0
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly four parameter sets' {
            (Get-Command -Name 'Set-SqlDscDatabaseDefaultFileGroup').ParameterSets.Count | Should-Be 4
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -DefaultFileGroup <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName   = 'ServerObjectSetFileStream'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -DefaultFileStreamFileGroup <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName   = 'DatabaseObjectSet'
                MockExpectedParameters = '-DatabaseObject <Database> -DefaultFileGroup <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName   = 'DatabaseObjectSetFileStream'
                MockExpectedParameters = '-DatabaseObject <Database> -DefaultFileStreamFileGroup <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use ServerObjectSet as the default parameter set' {
            (Get-Command -Name 'Set-SqlDscDatabaseDefaultFileGroup').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName           = 'ServerObjectSetFileStream'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName           = 'DatabaseObjectSet'
                MockExpectedPipelineParameters = @('DatabaseObject')
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseDefaultFileGroup'
                MockParameterSetName           = 'DatabaseObjectSetFileStream'
                MockExpectedPipelineParameters = @('DatabaseObject')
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFileGroup').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscDatabaseDefaultFileGroup').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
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

                $null = { Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $mockDatabase -WhatIf @parameters } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSDDFG0010,Set-SqlDscDatabaseDefaultFileGroup'
                $mockDatabase.$SetterCalls | Should-Be 0
                $mockDatabase.$OtherSetterCalls | Should-Be 0
            }
        }

        Context 'When previewing a filegroup of the wrong type' {
            It 'Should report the type mismatch without calling either setter' {
                $mockFileGroup.FileGroupType = $OtherType

                $null = {
                    Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name $mockDatabase.Name -Refresh -WhatIf @parameters
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSDDFG0009,Set-SqlDscDatabaseDefaultFileGroup'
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

        It 'Should report a missing database' {
            $message = InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }

            $null = { Set-SqlDscDatabaseDefaultFileGroup -ServerObject $mockServer -Name 'MissingDatabase' @parameters } |
                Should-Throw -ExceptionMessage ($message -f 'MissingDatabase')
            $mockDatabase.$SetterCalls | Should-Be 0
        }
    }
}
