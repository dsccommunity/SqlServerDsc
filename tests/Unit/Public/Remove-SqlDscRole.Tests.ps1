[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscRole' -Tag 'Public' {
    Context 'When the Roles collection cannot refresh' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockCachedObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockServer, 'Sales')
            $mockFirstObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockFirstServer, 'Sales')
            $mockNextObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockNextServer, 'Sales')
            $mockServer.Roles['Sales'] = $mockCachedObject
            $mockFirstServer.Roles['Sales'] = $mockFirstObject
            $mockNextServer.Roles['Sales'] = $mockNextObject

            foreach ($mockObject in @($mockFirstObject, $mockCachedObject, $mockNextObject))
            {
                Add-Member -InputObject $mockObject -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockObject -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockServer.Roles -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
            Add-Member -InputObject $mockFirstServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            Add-Member -InputObject $mockNextServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Remove-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockFirstObject.MockWrites | Should-Be 1
            $mockCachedObject.MockWrites | Should-Be 0
            $mockNextObject.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockError = {
                $mockServers | Remove-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockFirstObject.MockWrites | Should-Be 1
            $mockCachedObject.MockWrites | Should-Be 0
            $mockNextObject.MockWrites | Should-Be 0
        }
    }

    Context 'When removing a server role using ServerObject parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock role that can be removed using the actual SMO type
            $mockRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'CustomRole')
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -Force
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
            $mockRole | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                # Mock implementation
            } -Force

            # Create mock roles collection
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'CustomRole' = $mockRole
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should remove the server role successfully' {
            Mock -CommandName 'Write-Verbose'

            $null = Remove-SqlDscRole -ServerObject $mockServerObject -Name 'CustomRole' -Force
        }

        It 'Should call Refresh when Refresh parameter is specified' {
            Mock -CommandName 'Write-Verbose'

            # Create a fresh mock server with refresh tracking
            $script:refreshCalled = $false
            $mockServerWithRefresh = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerWithRefresh | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock role that can be removed
            $mockRoleWithRefresh = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerWithRefresh, 'CustomRole')
            $mockRoleWithRefresh | Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -Force
            $mockRoleWithRefresh | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerWithRefresh -Force
            $mockRoleWithRefresh | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                # Mock implementation
            } -Force

            $mockServerWithRefresh | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'CustomRole' = $mockRoleWithRefresh
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:refreshCalled = $true
                } -PassThru -Force
            } -Force

            Remove-SqlDscRole -ServerObject $mockServerWithRefresh -Name 'CustomRole' -Refresh -Force

            $script:refreshCalled | Should-BeTrue
        }

        It 'Should throw an error when role does not exist' {
            Mock -CommandName 'Write-Verbose'

            $null = { Remove-SqlDscRole -ServerObject $mockServerObject -Name 'NonExistentRole' -Force } |
                Should-Throw '*was not found*'
        }
    }

    Context 'When removing a server role using RoleObject parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock role that can be removed using the actual SMO type
            $mockRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'CustomRole')
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -Force
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
            $mockRole | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                # Mock implementation
            } -Force
        }

        It 'Should remove the server role successfully' {
            Mock -CommandName 'Write-Verbose'

            $null = Remove-SqlDscRole -RoleObject $mockRole -Force
        }
    }

    Context 'When trying to remove a built-in role' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock built-in role using the actual SMO type
            $mockBuiltInRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'sysadmin')
            $mockBuiltInRole | Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $true -Force
            $mockBuiltInRole | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force

            # Create mock roles collection
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'sysadmin' = $mockBuiltInRole
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should throw an error when trying to remove a built-in role using ServerObject' {
            Mock -CommandName 'Write-Verbose'

            $null = { Remove-SqlDscRole -ServerObject $mockServerObject -Name 'sysadmin' -Force } |
                Should-Throw '*Cannot remove built-in*'
        }

        It 'Should throw an error when trying to remove a built-in role using RoleObject' {
            Mock -CommandName 'Write-Verbose'

            $null = { Remove-SqlDscRole -RoleObject $mockBuiltInRole -Force } |
                Should-Throw '*Cannot remove built-in*'
        }
    }

    Context 'When role removal fails' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock role that fails to be removed using the actual SMO type
            $mockRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'CustomRole')
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'IsFixedRole' -Value $false -Force
            $mockRole | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
            $mockRole | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                throw 'Removal failed'
            } -Force

            # Create mock roles collection
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'CustomRole' = $mockRole
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should throw an error when role removal fails' {
            Mock -CommandName 'Write-Verbose'

            $null = { Remove-SqlDscRole -ServerObject $mockServerObject -Name 'CustomRole' -Force } |
                Should-Throw '*Failed to remove*'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Remove-SqlDscRole').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Remove-SqlDscRole'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Remove-SqlDscRole'
                MockParameterSetName   = 'RoleObject'
                MockExpectedParameters = '-RoleObject <ServerRole> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Remove-SqlDscRole'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Remove-SqlDscRole'
                MockParameterSetName           = 'RoleObject'
                MockExpectedPipelineParameters = @('RoleObject')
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
            $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscRole').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }
}
