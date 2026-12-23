[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscRole' -Tag 'Public' {
    Context 'When the Roles collection cannot refresh' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' } -MockWith {
                return $mockNewObject
            }
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockServer, $mockNextServer)

            $mockNewObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockNextServer, 'Sales')
            Add-Member -InputObject $mockNewObject -NotePropertyName MockWrites -NotePropertyValue 0
            Add-Member -InputObject $mockNewObject -MemberType ScriptMethod -Name Create -Force -Value {
                $this.MockWrites++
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
                $mockServers | New-SqlDscRole -Name 'Sales' -Refresh -Force
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockNewObject
            $result.Continued | Should-BeTrue
            $mockNewObject.MockWrites | Should-Be 1
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' -and $ArgumentList[0] -eq $mockNextServer
            }
        }

        It 'Should let a guarded caller catch the refresh failure before either write' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | New-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockNewObject.MockWrites | Should-Be 0
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            }
        }
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                ServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                Name = 'TestRole'
            }
        }
    }

    Context 'When creating a new server role' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock roles collection that returns null for new role
            $mockRoleCollection = @{}

            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return [PSCustomObject]@{
                    PSTypeName = 'MockRoleCollection'
                } | Add-Member -MemberType 'ScriptMethod' -Name 'get_Item' -Value {
                    param($roleName)
                    return $mockRoleCollection[$roleName]
                } -PassThru | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru
            } -Force
        }

        It 'Should create a new server role successfully' {
            Mock -CommandName 'Write-Verbose'

            # Create a mock role object that can be returned
            $mockNewRole = New-Object -TypeName Object
            $mockNewRole | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestRole' -Force
            $mockNewRole | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                # Mock implementation
            } -Force

            # Mock the New-Object call to return our mock role
            Mock -CommandName 'New-Object' -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            } -MockWith {
                return $mockNewRole
            }

            $result = New-SqlDscRole -ServerObject $mockServerObject -Name 'TestRole' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestRole'

            Should-Invoke -CommandName 'New-Object' -Exactly -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            } -Times 1
        }

        It 'Should set the owner when Owner parameter is specified' {
            Mock -CommandName 'Write-Verbose'

            # Create a mock role object that can be returned
            $mockNewRole = New-Object -TypeName Object
            $mockNewRole | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestRole' -Force
            $mockNewRole | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value $null -Force
            $mockNewRole | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                # Mock implementation
            } -Force

            # Mock the New-Object call to return our mock role
            Mock -CommandName 'New-Object' -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            } -MockWith {
                return $mockNewRole
            }

            $result = New-SqlDscRole -ServerObject $mockServerObject -Name 'TestRole' -Owner 'TestOwner' -Force

            $result.Owner | Should-Be 'TestOwner'
        }

        It 'Should call Refresh when Refresh parameter is specified' {
            Mock -CommandName 'Write-Verbose'

            # Create a mock role object that can be returned
            $mockNewRole = New-Object -TypeName Object
            $mockNewRole | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestRole' -Force
            $mockNewRole | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                # Mock implementation
            } -Force

            # Mock the New-Object call to return our mock role
            Mock -CommandName 'New-Object' -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            } -MockWith {
                return $mockNewRole
            }

            # Create a fresh mock server with refresh tracking
            $script:refreshCalled = $false
            $mockServerWithRefresh = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerWithRefresh | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerWithRefresh | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return [PSCustomObject]@{
                    PSTypeName = 'MockRoleCollection'
                } | Add-Member -MemberType 'ScriptMethod' -Name 'get_Item' -Value {
                    param($roleName)
                    return $null  # No existing roles
                } -PassThru | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:refreshCalled = $true
                } -PassThru
            } -Force

            New-SqlDscRole -ServerObject $mockServerWithRefresh -Name 'TestRole' -Refresh -Force

            $script:refreshCalled | Should-BeTrue
        }
    }

    Context 'When the server role already exists' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock existing role
            $mockExistingRole = New-Object -TypeName Object
            $mockExistingRole | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'ExistingRole' -Force

            # Create mock roles collection that returns the existing role
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'ExistingRole' = $mockExistingRole
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should throw an error when role already exists' {
            Mock -CommandName 'Write-Verbose'

            # Don't need to mock New-Object here since the command should fail before reaching that point
            $null = { New-SqlDscRole -ServerObject $mockServerObject -Name 'ExistingRole' -Force } |
                Should-Throw '*already exists*'
        }
    }

    Context 'When role creation fails' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            # Create mock roles collection that returns null for new role
            $mockRoleCollection = @{}

            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return [PSCustomObject]@{
                    PSTypeName = 'MockRoleCollection'
                } | Add-Member -MemberType 'ScriptMethod' -Name 'get_Item' -Value {
                    param($roleName)
                    return $mockRoleCollection[$roleName]
                } -PassThru | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru
            } -Force
        }

        It 'Should throw an error when role creation fails' {
            Mock -CommandName 'Write-Verbose'

            # Create a mock role object that fails to create
            $mockNewRole = New-Object -TypeName Object
            $mockNewRole | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestRole' -Force
            $mockNewRole | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                throw 'Creation failed'
            } -Force

            # Mock the New-Object call to return our failing mock role
            Mock -CommandName 'New-Object' -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole'
            } -MockWith {
                return $mockNewRole
            }

            $null = { New-SqlDscRole -ServerObject $mockServerObject -Name 'TestRole' -Force } |
                Should-Throw -ExceptionMessage '*Failed to create*'
        }
    }

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set __AllParameterSets' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [-Name] <String> [[-Owner] <String>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscRole').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscRole').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscRole').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Owner as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscRole').Parameters['Owner']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have Force as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscRole').Parameters['Force']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have Refresh as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscRole').Parameters['Refresh']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }
}
