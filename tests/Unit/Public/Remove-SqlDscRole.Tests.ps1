[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscRole' -Tag 'Public' {
    Context 'When the Roles collection cannot refresh' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockServer, $mockNextServer)

            $mockCachedObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockServer, 'Sales')
            $mockNextObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockNextServer, 'Sales')
            $mockServer.Roles['Sales'] = $mockCachedObject
            $mockNextServer.Roles['Sales'] = $mockNextObject

            foreach ($object in @($mockCachedObject, $mockNextObject))
            {
                Add-Member -InputObject $object -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $object -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockServer.Roles -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
            Add-Member -InputObject $mockNextServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
        }

        It 'Should skip the write on the failed server and process the next server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Remove-SqlDscRole -Name 'Sales' -Refresh -Force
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
                $mockServers | Remove-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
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

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObject'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'RoleObject'
                ExpectedParameters = '-RoleObject <ServerRole> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Remove-SqlDscRole').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Remove-SqlDscRole').Parameters['ServerObject']
            $serverObjectParameterSet = $parameterInfo.ParameterSets['ServerObject']
            $serverObjectParameterSet.IsMandatory | Should-BeTrue
        }

        It 'Should have Name as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Remove-SqlDscRole').Parameters['Name']
            $nameParameterSet = $parameterInfo.ParameterSets['ServerObject']
            $nameParameterSet.IsMandatory | Should-BeTrue
        }

        It 'Should have RoleObject as a mandatory parameter in RoleObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Remove-SqlDscRole').Parameters['RoleObject']
            $roleObjectParameterSet = $parameterInfo.ParameterSets['RoleObject']
            $roleObjectParameterSet.IsMandatory | Should-BeTrue
        }

        It 'Should have Force as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Remove-SqlDscRole').Parameters['Force']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have Refresh as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Remove-SqlDscRole').Parameters['Refresh']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }
}
