<#
    .SYNOPSIS
        Unit tests for Disable-SqlDscDatabaseSnapshotIsolation.

    .DESCRIPTION
        Unit tests for Disable-SqlDscDatabaseSnapshotIsolation.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscDatabaseSnapshotIsolation' -Tag 'Public' {
    Context 'When the database refresh fails after a successful write' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockFailedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockFirstDatabase, $mockFailedDatabase, $mockNextDatabase)

            foreach ($mockDatabase in $mockDatabases)
            {
                $mockDatabase.SnapshotIsolationState = 'Enabled'
                Add-Member -InputObject $mockDatabase -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetSnapshotIsolation -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockFailedDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should return only the first and third databases after the second refresh fails' {
            $mockResult = @($mockDatabases | Disable-SqlDscDatabaseSnapshotIsolation -Force -PassThru -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockNextDatabase
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockFailedDatabase.MockWrites | Should-Be 1
            $mockNextDatabase.MockWrites | Should-Be 1
        }

        It 'Should skip the third write after the second refresh fails with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockDatabases | Disable-SqlDscDatabaseSnapshotIsolation -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockFailedDatabase.MockWrites | Should-Be 1
            $mockNextDatabase.MockWrites | Should-Be 0
        }
    }

    Context 'When the command has proper parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Disable-SqlDscDatabaseSnapshotIsolation'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Disable-SqlDscDatabaseSnapshotIsolation'
                MockParameterSetName   = 'DatabaseObjectSet'
                MockExpectedParameters = '-DatabaseObject <Database> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            (Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Disable-SqlDscDatabaseSnapshotIsolation'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Disable-SqlDscDatabaseSnapshotIsolation'
                MockParameterSetName           = 'DatabaseObjectSet'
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
            $mockCmdletBinding = (Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Disable-SqlDscDatabaseSnapshotIsolation').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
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
