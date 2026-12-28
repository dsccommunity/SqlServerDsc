<#
    .SYNOPSIS
        Unit tests for Set-SqlDscDatabaseOwner.

    .DESCRIPTION
        Unit tests for Set-SqlDscDatabaseOwner.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscDatabaseOwner' -Tag 'Public' {
    Context 'When the database refresh fails after a successful write' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockFailedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockFirstDatabase, $mockFailedDatabase, $mockNextDatabase)

            foreach ($mockDatabase in $mockDatabases)
            {
                Add-Member -InputObject $mockDatabase -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetOwner -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockFailedDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should return only the first and third databases after the second refresh fails' {
            $mockResult = @($mockDatabases | Set-SqlDscDatabaseOwner -OwnerName 'NewOwner' -Force -PassThru -ErrorAction 'Continue' 2>&1)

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
                $mockDatabases | Set-SqlDscDatabaseOwner -OwnerName 'NewOwner' -Force -PassThru -ErrorAction 'Stop' |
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

    Context 'When setting database owner using ServerObject and Name' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'OldOwner' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $script:setOwnerCalled = $false
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                param($OwnerName)
                $script:setOwnerCalled = $true
                $this.Owner = $OwnerName
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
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

        It 'Should set database owner successfully' {
            $script:setOwnerCalled = $false
            $null = Set-SqlDscDatabaseOwner -ServerObject $mockServerObject -Name 'TestDatabase' -OwnerName 'sa' -Force
            $mockDatabaseObject.Owner | Should-Be 'sa'
            $script:setOwnerCalled | Should-BeTrue -Because 'SetOwner should be called to change the owner'
        }

        It 'Should return a database object when PassThru is specified' {
            # Reset owner to ensure the test starts with a different owner
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerCalled = $false
            $result = Set-SqlDscDatabaseOwner -ServerObject $mockServerObject -Name 'TestDatabase' -OwnerName 'sa' -Force -PassThru
            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
        }

        It 'Should refresh database properties when Refresh is specified' {
            # Reset owner for this test
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerCalled = $false
            $null = Set-SqlDscDatabaseOwner -ServerObject $mockServerObject -Name 'TestDatabase' -OwnerName 'sa' -Force -Refresh
            $mockDatabaseObject.Owner | Should-Be 'sa'
        }

        It 'Should call SetOwner with correct owner name' {
            # Reset owner for this test
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerCalled = $false
            $null = Set-SqlDscDatabaseOwner -ServerObject $mockServerObject -Name 'TestDatabase' -OwnerName 'NewOwner' -Force
            $mockDatabaseObject.Owner | Should-Be 'NewOwner'
            $script:setOwnerCalled | Should-BeTrue -Because 'SetOwner should be called to change the owner'
        }
    }

    Context 'When setting database owner using DatabaseObject' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'OldOwner' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $script:setOwnerCalled = $false
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                param($OwnerName)
                $script:setOwnerCalled = $true
                $this.Owner = $OwnerName
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should set database owner successfully' {
            $script:setOwnerCalled = $false
            $null = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -Force
            $mockDatabaseObject.Owner | Should-Be 'sa'
            $script:setOwnerCalled | Should-BeTrue -Because 'SetOwner should be called to change the owner'
        }

        It 'Should return a database object when PassThru is specified' {
            # Reset owner to ensure the test starts with a different owner
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerCalled = $false
            $result = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -Force -PassThru
            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
        }

        It 'Should call SetOwner with correct owner name' {
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerCalled = $false
            $null = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'DomainUser' -Force
            $mockDatabaseObject.Owner | Should-Be 'DomainUser'
            $script:setOwnerCalled | Should-BeTrue -Because 'SetOwner should be called to change the owner'
        }
    }

    Context 'When owner is already set to desired value' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'sa' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            # Track whether SetOwner was called using script-scoped variables
            $script:setOwnerCalled = $false
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                param($OwnerName)
                $script:setOwnerCalled = $true
                $this.Owner = $OwnerName
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should not call SetOwner when owner already matches the desired value' {
            # Reset the flags before the test
            $script:setOwnerCalled = $false

            # The command should skip calling SetOwner when the owner already matches
            $null = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -Force

            # Verify SetOwner was not called (idempotent behavior)
            $script:setOwnerCalled | Should-BeFalse -Because 'SetOwner should not be called when the owner already matches'
            $mockDatabaseObject.Owner | Should-Be 'sa'
        }
    }

    Context 'When database modification fails' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'OldOwner' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                param($OwnerName)
                throw 'Simulated SetOwner() failure'
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should throw error when SetOwner() fails' {
            $null = { Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -Force } |
                Should-Throw -ExceptionMessage '*Failed to set owner of database*'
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
            $null = { Set-SqlDscDatabaseOwner -ServerObject $mockServerObject -Name 'NonExistentDatabase' -OwnerName 'sa' -Force } |
                Should-Throw -ExceptionMessage '*Database * was not found*'
        }
    }

    Context 'When using DropExistingUser parameter' {
        BeforeAll {
            $script:setOwnerParameters = $null

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'OldOwner' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                param(
                    [Parameter(Position = 0)]
                    [string]$OwnerName,
                    [Parameter(Position = 1)]
                    [bool]$DropExistingUser = $false
                )
                $script:setOwnerParameters = @{
                    OwnerName = $OwnerName
                    DropExistingUser = $DropExistingUser
                }
                $this.Owner = $OwnerName
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                # Mock implementation - in real SMO this updates properties from server
            } -Force
        }

        It 'Should call SetOwner with dropExistingUser set to true when DropExistingUser is specified' {
            $script:setOwnerParameters = $null
            $null = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -DropExistingUser -Force

            $script:setOwnerParameters | Should-BeTruthy
            $script:setOwnerParameters.OwnerName | Should-Be 'sa'
            $script:setOwnerParameters.DropExistingUser | Should-BeTrue
        }

        It 'Should call SetOwner with only ownerName parameter when DropExistingUser is not specified' {
            # Reset owner for this test
            $mockDatabaseObject.Owner = 'OldOwner'
            $script:setOwnerParameters = $null
            $null = Set-SqlDscDatabaseOwner -DatabaseObject $mockDatabaseObject -OwnerName 'sa' -Force

            $script:setOwnerParameters | Should-BeTruthy
            $script:setOwnerParameters.OwnerName | Should-Be 'sa'
            $script:setOwnerParameters.DropExistingUser | Should-BeFalse
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscDatabaseOwner').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscDatabaseOwner'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -OwnerName <string> [-Refresh] [-DropExistingUser] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseOwner'
                MockParameterSetName   = 'DatabaseObjectSet'
                MockExpectedParameters = '-DatabaseObject <Database> -OwnerName <string> [-DropExistingUser] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            (Get-Command -Name 'Set-SqlDscDatabaseOwner').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Set-SqlDscDatabaseOwner'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseOwner'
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
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscDatabaseOwner').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscDatabaseOwner').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
