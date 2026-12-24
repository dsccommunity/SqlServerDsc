<#
    .SYNOPSIS
        Unit tests for Suspend-SqlDscDatabase.

    .DESCRIPTION
        Unit tests for Suspend-SqlDscDatabase.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Suspend-SqlDscDatabase' -Tag 'Public' {
    Context 'When Get-SqlDscDatabase fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Suspend-SqlDscDatabase -ServerObject $mockServer -Name 'Sales' -Force } |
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
                Add-Member -InputObject $database -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $database -MemberType ScriptMethod -Name SetOffline -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should report the failure, suppress stale output and process the next database' {
            $records = @($mockDatabases | Suspend-SqlDscDatabase -Force -PassThru -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockNextDatabase
            $mockDatabase.MockWrites | Should-Be 1
            $mockNextDatabase.MockWrites | Should-Be 1
        }
    }

    Context 'When the command has proper parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Suspend-SqlDscDatabase').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Suspend-SqlDscDatabase'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Suspend-SqlDscDatabase'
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
            (Get-Command -Name 'Suspend-SqlDscDatabase').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Suspend-SqlDscDatabase'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Suspend-SqlDscDatabase'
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Suspend-SqlDscDatabase').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Suspend-SqlDscDatabase').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When taking a database offline using ServerObject and Name' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should take the database offline and not throw' {
            $null = Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -Scope It -Times 1
        }

        It 'Should call Get-SqlDscDatabase with Refresh when specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            $null = Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh -Force

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should return the database object when PassThru is specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            $result = Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -PassThru -Force

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be 'TestDatabase'
        }

        It 'Should not take the database offline when database is already offline' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline

            $null = Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)
        }
    }

    Context 'When taking a database offline using DatabaseObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal
        }

        It 'Should take the database offline using DatabaseObject parameter' {
            $null = Suspend-SqlDscDatabase -DatabaseObject $mockDatabaseObject -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)
        }

        It 'Should return the database object when PassThru is specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            $result = Suspend-SqlDscDatabase -DatabaseObject $mockDatabaseObject -PassThru -Force

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be 'TestDatabase'
        }
    }

    Context 'When taking a database offline via pipeline using ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should take the database offline via pipeline' {
            $null = $mockServerObject | Suspend-SqlDscDatabase -Name 'TestDatabase' -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)
        }
    }

    Context 'When taking a database offline via pipeline using DatabaseObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal
        }

        It 'Should take the database offline via pipeline' {
            $null = $mockDatabaseObject | Suspend-SqlDscDatabase -Force

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline)
        }
    }

    Context 'When using Force parameter to disconnect active users' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            $script:killAllProcessesCalled = $false

            # Override KillAllProcesses to track if it was called
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name KillAllProcesses -Value {
                param($DatabaseName)

                $script:killAllProcessesCalled = $true
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should call KillAllProcesses when Force parameter is specified' {
            $script:killAllProcessesCalled = $false

            Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force -Confirm:$false

            $script:killAllProcessesCalled | Should-BeTrue
        }

        It 'Should not call KillAllProcesses when Force parameter is not specified' {
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal
            $script:killAllProcessesCalled = $false

            Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Confirm:$false

            $script:killAllProcessesCalled | Should-BeFalse
        }
    }

    Context 'When WhatIf is used' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should not take the database offline when WhatIf is specified' {
            $null = Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -WhatIf

            $mockDatabaseObject.Status | Should-Be ([Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal)
        }
    }

    Context 'When an error occurs during the operation' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'TestDatabase')
            $mockDatabaseObject.Status = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal

            # Override SetOffline to throw an exception
            $mockDatabaseObject | Add-Member -MemberType ScriptMethod -Name SetOffline -Value {
                throw 'Failed to take database offline'
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }
        }

        It 'Should throw a terminating error when SetOffline fails' {
            $null = { Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Confirm:$false } | Should-Throw -ExceptionMessage '*Failed to take database*offline*'
        }

        It 'Should throw a terminating error when KillAllProcesses fails' {
            # Override KillAllProcesses to throw an exception
            $mockServerObject | Add-Member -MemberType ScriptMethod -Name KillAllProcesses -Value {
                throw 'Failed to kill processes'
            } -Force

            $null = { Suspend-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force -Confirm:$false } | Should-Throw -ExceptionMessage '*Failed to kill processes*'
        }
    }
}
