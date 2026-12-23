<#
    .SYNOPSIS
        Unit tests for Disable-SqlDscDatabaseSnapshotIsolation.

    .DESCRIPTION
        Unit tests for Disable-SqlDscDatabaseSnapshotIsolation.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscDatabaseSnapshotIsolation' -Tag 'Public' {
    Context 'When the named database is missing' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockObject.SnapshotIsolationState = [Microsoft.SqlServer.Management.Smo.SnapshotIsolationState]::Enabled
            $mockObject | Add-Member -NotePropertyName MockWrites -NotePropertyValue 0
            $mockObject | Add-Member -MemberType ScriptMethod -Name SetSnapshotIsolation -Force -Value { $this.MockWrites++ }
            $mockServer.Databases.Add($mockObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'Sales'
        }

        It 'Should stop without a result and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServer -Name 'Sales' -Force -PassThru
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.MockWrites | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing database error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServer -Name 'Sales' -Force -PassThru -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.MockWrites | Should-Be 0
        }
    }

    Context 'When the database refresh fails after a successful write' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockDatabase, $mockNextDatabase)

            foreach ($database in $mockDatabases)
            {
                $database.SnapshotIsolationState = 'Enabled'
                Add-Member -InputObject $database -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $database -MemberType ScriptMethod -Name SetSnapshotIsolation -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should report the failure, suppress stale output and process the next database by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockDatabases | Disable-SqlDscDatabaseSnapshotIsolation -Force -PassThru
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockNextDatabase
            $result.Continued | Should-BeTrue
            $mockDatabase.MockWrites | Should-Be 1
            $mockNextDatabase.MockWrites | Should-Be 1
        }

        It 'Should let a guarded caller catch the failure without stale output or a second write' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockDatabases | Disable-SqlDscDatabaseSnapshotIsolation -Force -PassThru -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockDatabase.MockWrites | Should-Be 1
            $mockNextDatabase.MockWrites | Should-Be 0
        }
    }

    Context 'When the command has proper parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObjectSet'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSet'
                ExpectedParameters = '-DatabaseObject <Database> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When verifying parameter properties' {
        BeforeAll {
            $command = Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation'
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = $command.Parameters['ServerObject']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = $command.Parameters['Name']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have DatabaseObject as a mandatory parameter' {
            $parameterInfo = $command.Parameters['DatabaseObject']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }
    }

    Context 'When disabling snapshot isolation using ServerObject and Name' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'SnapshotIsolationState' -Value 'Enabled' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                return $mockParent
            } -Force

            $script:setSnapshotIsolationCalled = $false
            $script:setSnapshotIsolationValue = $null
            $script:refreshCalled = $false

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetSnapshotIsolation' -Value {
                param($Enable)

                $script:setSnapshotIsolationCalled = $true
                $script:setSnapshotIsolationValue = $Enable

                if ($Enable)
                {
                    $this.SnapshotIsolationState = 'Enabled'
                }
                else
                {
                    $this.SnapshotIsolationState = 'Disabled'
                }
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
                $script:refreshCalled = $true
            } -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseObject
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should call SetSnapshotIsolation with false and change state to Disabled' {
            $script:setSnapshotIsolationCalled = $false
            $script:setSnapshotIsolationValue = $null

            $null = Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $mockDatabaseObject.SnapshotIsolationState | Should-Be 'Disabled'
            $script:setSnapshotIsolationCalled | Should-BeTrue -Because 'SetSnapshotIsolation should be called to disable snapshot isolation'
            $script:setSnapshotIsolationValue | Should-BeFalse -Because 'SetSnapshotIsolation should be called with $false'
        }

        It 'Should return a database object when PassThru is specified' {
            # Reset state to ensure the test starts with snapshot isolation enabled
            $mockDatabaseObject.SnapshotIsolationState = 'Enabled'
            $script:setSnapshotIsolationCalled = $false

            $result = Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServerObject -Name 'TestDatabase' -Force -PassThru

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
        }

        It 'Should disable snapshot isolation when Refresh is specified' {
            # Reset state for this test
            $mockDatabaseObject.SnapshotIsolationState = 'Enabled'
            $script:setSnapshotIsolationCalled = $false
            $script:refreshCalled = $false

            $null = Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServerObject -Name 'TestDatabase' -Force -Refresh

            $mockDatabaseObject.SnapshotIsolationState | Should-Be 'Disabled'
            $script:refreshCalled | Should-BeTrue -Because 'Refresh should be called when -Refresh is specified'
        }
    }

    Context 'When disabling snapshot isolation using DatabaseObject' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'SnapshotIsolationState' -Value 'Enabled' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                return $mockParent
            } -Force

            $script:setSnapshotIsolationCalled = $false
            $script:setSnapshotIsolationValue = $null

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetSnapshotIsolation' -Value {
                param($Enable)

                $script:setSnapshotIsolationCalled = $true
                $script:setSnapshotIsolationValue = $Enable

                if ($Enable)
                {
                    $this.SnapshotIsolationState = 'Enabled'
                }
                else
                {
                    $this.SnapshotIsolationState = 'Disabled'
                }
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should call SetSnapshotIsolation with false and change state to Disabled' {
            $script:setSnapshotIsolationCalled = $false
            $script:setSnapshotIsolationValue = $null

            $null = Disable-SqlDscDatabaseSnapshotIsolation -DatabaseObject $mockDatabaseObject -Force

            $mockDatabaseObject.SnapshotIsolationState | Should-Be 'Disabled'
            $script:setSnapshotIsolationCalled | Should-BeTrue -Because 'SetSnapshotIsolation should be called'
            $script:setSnapshotIsolationValue | Should-BeFalse -Because 'SetSnapshotIsolation should be called with $false'
        }

        It 'Should return a database object when PassThru is specified' {
            # Reset state to ensure the test starts with snapshot isolation enabled
            $mockDatabaseObject.SnapshotIsolationState = 'Enabled'
            $script:setSnapshotIsolationCalled = $false

            $result = Disable-SqlDscDatabaseSnapshotIsolation -DatabaseObject $mockDatabaseObject -Force -PassThru

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
        }
    }

    Context 'When snapshot isolation is already disabled' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'SnapshotIsolationState' -Value 'Disabled' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                return $mockParent
            } -Force

            # Track whether SetSnapshotIsolation was called using script-scoped variables
            $script:setSnapshotIsolationCalled = $false

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetSnapshotIsolation' -Value {
                param($Enable)

                $script:setSnapshotIsolationCalled = $true

                if ($Enable)
                {
                    $this.SnapshotIsolationState = 'Enabled'
                }
                else
                {
                    $this.SnapshotIsolationState = 'Disabled'
                }
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should not call SetSnapshotIsolation when snapshot isolation is already disabled' {
            # Reset the flags before the test
            $script:setSnapshotIsolationCalled = $false

            $null = Disable-SqlDscDatabaseSnapshotIsolation -DatabaseObject $mockDatabaseObject -Force

            $script:setSnapshotIsolationCalled | Should-BeFalse -Because 'SetSnapshotIsolation should not be called when snapshot isolation is already disabled'
            $mockDatabaseObject.SnapshotIsolationState | Should-Be 'Disabled'
        }
    }

    Context 'When database modification fails' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'SnapshotIsolationState' -Value 'Enabled' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                return $mockParent
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetSnapshotIsolation' -Value {
                param($Enable)

                throw 'Simulated SetSnapshotIsolation() failure'
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should throw error when SetSnapshotIsolation() fails' {
            $null = { Disable-SqlDscDatabaseSnapshotIsolation -DatabaseObject $mockDatabaseObject -Force } |
                Should-Throw -ExceptionMessage '*Failed to disable snapshot isolation for database*'
        }
    }

    Context 'When database does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should throw error when database does not exist' {
            $null = { Disable-SqlDscDatabaseSnapshotIsolation -ServerObject $mockServerObject -Name 'NonExistentDatabase' -Force } |
                Should-Throw -ExceptionMessage '*Database * was not found*'
        }
    }
}
