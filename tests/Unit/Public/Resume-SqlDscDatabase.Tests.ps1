<#
    .SYNOPSIS
        Unit tests for Resume-SqlDscDatabase.

    .DESCRIPTION
        Unit tests for Resume-SqlDscDatabase.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Resume-SqlDscDatabase' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockThirdDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockThirdServer, 'Sales')

            foreach ($mockDatabase in @($mockFirstDatabase, $mockThirdDatabase))
            {
                $mockDatabase.Status = 'Offline'
                Add-Member -InputObject $mockDatabase -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetOnline -Force -Value {
                    $this.MockWrites++
                }
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstDatabase
                }

                return $mockThirdDatabase
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Resume-SqlDscDatabase -Name 'Sales' -Force -PassThru -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            $mockResult[2] | Should-BeSame $mockThirdDatabase
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 3 -Scope It
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockThirdDatabase.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $null = {
                $mockServers | Resume-SqlDscDatabase -Name 'Sales' -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscDatabase -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockThirdDatabase.MockWrites | Should-Be 0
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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the database refresh fails after a successful write' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockFailedDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockDatabases = @($mockFirstDatabase, $mockFailedDatabase, $mockNextDatabase)

            foreach ($mockDatabase in $mockDatabases)
            {
                $mockDatabase.Status = 'Offline'
                Add-Member -InputObject $mockDatabase -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetOnline -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockFailedDatabase -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should return only the first and third databases after the second refresh fails' {
            $mockResult = @($mockDatabases | Resume-SqlDscDatabase -Force -PassThru -ErrorAction 'Continue' 2>&1)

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
                $mockDatabases | Resume-SqlDscDatabase -Force -PassThru -ErrorAction 'Stop' |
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
            (Get-Command -Name 'Resume-SqlDscDatabase').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Resume-SqlDscDatabase'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Resume-SqlDscDatabase'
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
            (Get-Command -Name 'Resume-SqlDscDatabase').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Resume-SqlDscDatabase'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Resume-SqlDscDatabase'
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
            $mockCmdletBinding = (Get-Command -Name 'Resume-SqlDscDatabase').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Resume-SqlDscDatabase').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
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
            $null = { Resume-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Failed to bring database*online*'
        }
    }
}
