<#
    .SYNOPSIS
        Unit tests for Resume-SqlDscDatabase.

    .DESCRIPTION
        Unit tests for Resume-SqlDscDatabase.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Resume-SqlDscDatabase' -Tag 'Public' {
    Context 'When the named database is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerWithObject, 'Sales')
            $mockObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline
            $mockObject | Add-Member -NotePropertyName MockWrites -NotePropertyValue 0
            $mockObject | Add-Member -MemberType ScriptMethod -Name SetOnline -Force -Value { $this.MockWrites++ }
            $mockServerWithObject.Databases.Add($mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Resume-SqlDscDatabase -Name 'Sales' -Force -PassThru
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
                $mockServers | Resume-SqlDscDatabase -Name 'Sales' -Force -PassThru -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.MockWrites | Should-Be 0
        }
    }

    Context 'When Get-SqlDscDatabase fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Resume-SqlDscDatabase -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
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
                $database.Status = 'Offline'
                Add-Member -InputObject $database -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $database -MemberType ScriptMethod -Name SetOnline -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should report the failure, suppress stale output and process the next database by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockDatabases | Resume-SqlDscDatabase -Force -PassThru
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
                $mockDatabases | Resume-SqlDscDatabase -Force -PassThru -ErrorAction 'Stop'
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
            $result = (Get-Command -Name 'Resume-SqlDscDatabase').ParameterSets |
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
            $command = Get-Command -Name 'Resume-SqlDscDatabase'
        }

        It 'Should have ServerObject as a mandatory parameter in ServerObjectSet' {
            $parameterInfo = $command.Parameters['ServerObject']

            $parameterInfo.ParameterSets['ServerObjectSet'].IsMandatory | Should-BeTrue
        }

        It 'Should have Name as a mandatory parameter in ServerObjectSet' {
            $parameterInfo = $command.Parameters['Name']

            $parameterInfo.ParameterSets['ServerObjectSet'].IsMandatory | Should-BeTrue
        }

        It 'Should have DatabaseObject as a mandatory parameter in DatabaseObjectSet' {
            $parameterInfo = $command.Parameters['DatabaseObject']

            $parameterInfo.ParameterSets['DatabaseObjectSet'].IsMandatory | Should-BeTrue
        }
    }

    Context 'When bringing a database online using ServerObject and Name' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should bring the database online and not throw' {
            $null = Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -Scope It -Times 1
        }

        It 'Should call Get-SqlDscDatabase with Refresh when specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            $null = Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh -Force

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should return the database object when PassThru is specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            $result = Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -PassThru -Force

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be 'TestDatabase'
        }

        It 'Should not bring the database online when database is already online' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            $null = Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)
        }
    }

    Context 'When bringing a database online using DatabaseObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline
        }

        It 'Should bring the database online using DatabaseObject parameter' {
            $null = Resume-SqlDscDatabase -DatabaseObject $mockDatabaseObject -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)
        }

        It 'Should return the database object when PassThru is specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            $result = Resume-SqlDscDatabase -DatabaseObject $mockDatabaseObject -PassThru -Force

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be 'TestDatabase'
        }
    }

    Context 'When bringing a database online via pipeline using ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should bring the database online via pipeline' {
            $null = $mockServerObject | Resume-SqlDscDatabase -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)
        }
    }

    Context 'When bringing a database online via pipeline using DatabaseObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline
        }

        It 'Should bring the database online via pipeline' {
            $null = $mockDatabaseObject | Resume-SqlDscDatabase -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)
        }
    }

    Context 'When WhatIf is used' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should not bring the database online when WhatIf is specified' {
            $null = Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -WhatIf

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)
        }
    }

    Context 'When an error occurs during the operation' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            # Override SetOnline to throw an exception
            $mockDatabaseObject | Add-Member -MemberType ScriptMethod -Name SetOnline -Value {
                throw 'Failed to bring database online'
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should throw a terminating error when SetOnline fails' {
            $null = { Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force } | Should-Throw -ExceptionMessage '*Failed to bring database*online*'
        }
    }
}
