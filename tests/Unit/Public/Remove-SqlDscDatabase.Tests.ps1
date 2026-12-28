[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscDatabase' -Tag 'Public' {
    Context 'When Alter fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockDatabase | Add-Member -MemberType ScriptMethod -Name Alter -Force -Value {
                throw 'Database is locked'
            }
        }

        It 'Should report the failure to drop connections' {
            $null = { Remove-SqlDscDatabase -DatabaseObject $mockDatabase -Force -DropConnections } |
                Should-Throw -FullyQualifiedErrorId 'RSDD0004,Remove-SqlDscDatabase'
        }
    }

    Context 'When Drop fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockDatabase | Add-Member -MemberType ScriptMethod -Name Drop -Force -Value {
                throw 'Database is locked'
            }
        }

        It 'Should report the failure to drop the database' {
            $null = { Remove-SqlDscDatabase -DatabaseObject $mockDatabase -Force } |
                Should-Throw -FullyQualifiedErrorId 'RSDD0005,Remove-SqlDscDatabase'
        }
    }

    Context 'When the Databases collection cannot refresh' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockCachedObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockFirstObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockNextObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')
            $mockServer.Databases.Add($mockCachedObject)
            $mockFirstServer.Databases.Add($mockFirstObject)
            $mockNextServer.Databases.Add($mockNextObject)

            foreach ($mockObject in @($mockFirstObject, $mockCachedObject, $mockNextObject))
            {
                Add-Member -InputObject $mockObject -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockObject -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Remove-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockFirstObject.MockWrites | Should-Be 1
            $mockCachedObject.MockWrites | Should-Be 0
            $mockNextObject.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockError = {
                $mockServers | Remove-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockFirstObject.MockWrites | Should-Be 1
            $mockCachedObject.MockWrites | Should-Be 0
            $mockNextObject.MockWrites | Should-Be 0
        }
    }

    Context 'When removing a database using ServerObject and Name' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                # Mock implementation
            } -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseObject
                    'master' = $mockDatabaseObject
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should remove database successfully' {
            $null = Remove-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force
        }

        It 'Should throw error when database does not exist' {
            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Remove_SqlDscDatabase_NotFound -f 'NonExistentDatabase'
            }

            $null = { Remove-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -Force } |
                Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage) -FullyQualifiedErrorId 'RSDD0002,Remove-SqlDscDatabase'
        }

        It 'Should throw error when trying to remove system database' {
            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Database_CannotRemoveSystem -f 'master'
            }

            $null = { Remove-SqlDscDatabase -ServerObject $mockServerObject -Name 'master' -Force } |
                Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage) -FullyQualifiedErrorId 'RSDD0001,Remove-SqlDscDatabase'
        }
    }

    Context 'When removing a database using DatabaseObject' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                # Mock implementation
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'UserAccess' -Value 'Multiple' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                # Mock implementation
            } -Force
        }

        It 'Should remove database successfully using database object' {
            $null = Remove-SqlDscDatabase -DatabaseObject $mockDatabaseObject -Force
        }

        It 'Should throw error when trying to remove system database using DatabaseObject' {
            $mockSystemDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockSystemDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'master' -Force
            $mockSystemDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force

            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Database_CannotRemoveSystem -f 'master'
            }

            $null = { Remove-SqlDscDatabase -DatabaseObject $mockSystemDatabaseObject -Force } |
                Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage) -FullyQualifiedErrorId 'RSDD0001,Remove-SqlDscDatabase'
        }
    }

    Context 'When using DropConnections parameter' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'UserAccess' -Value 'Multiple' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                return $mockParent
            } -Force

            $script:alterCalled = $false
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:alterCalled = $true
                if ($this.UserAccess -ne 'Single') {
                    throw 'UserAccess should be set to Single before calling Alter'
                }
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                if (-not $script:alterCalled) {
                    throw 'Alter should be called before Drop when DropConnections is specified'
                }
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

        It 'Should drop all active connections before removing database with ServerObject' {
            $script:alterCalled = $false
            $mockDatabaseObject.UserAccess = 'Multiple'

            $null = Remove-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -DropConnections -Force

            $script:alterCalled | Should-BeTrue
            $mockDatabaseObject.UserAccess | Should-Be 'Single'
        }

        It 'Should drop all active connections before removing database with DatabaseObject' {
            $script:alterCalled = $false
            $mockDatabaseObject.UserAccess = 'Multiple'

            $null = Remove-SqlDscDatabase -DatabaseObject $mockDatabaseObject -DropConnections -Force

            $script:alterCalled | Should-BeTrue
            $mockDatabaseObject.UserAccess | Should-Be 'Single'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Remove-SqlDscDatabase').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Remove-SqlDscDatabase'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-DropConnections] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Remove-SqlDscDatabase'
                MockParameterSetName   = 'DatabaseObject'
                MockExpectedParameters = '-DatabaseObject <Database> [-Force] [-DropConnections] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Remove-SqlDscDatabase'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Remove-SqlDscDatabase'
                MockParameterSetName           = 'DatabaseObject'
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscDatabase').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }
}
