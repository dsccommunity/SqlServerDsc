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
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockServer, $mockNextServer)

            $mockCachedObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')
            $mockServer.Databases.Add($mockCachedObject)
            $mockNextServer.Databases.Add($mockNextObject)

            foreach ($object in @($mockCachedObject, $mockNextObject))
            {
                Add-Member -InputObject $object -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $object -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should skip the write on the failed server and process the next server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Remove-SqlDscDatabase -Name 'Sales' -Refresh -Force
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockCachedObject.MockWrites | Should-Be 0
            $mockNextObject.MockWrites | Should-Be 1
        }

        It 'Should let a guarded caller catch the refresh failure before either write' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Remove-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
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

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set ServerObject' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObject'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-DropConnections] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Remove-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have the correct parameters in parameter set DatabaseObject' -ForEach @(
            @{
                ExpectedParameterSetName = 'DatabaseObject'
                ExpectedParameters = '-DatabaseObject <Database> [-Force] [-DropConnections] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Remove-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }
}
