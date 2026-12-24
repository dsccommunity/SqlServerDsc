[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscRole' -Tag 'Public' {
    Context 'When the Roles collection cannot refresh' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' } -MockWith {
                if ($ArgumentList[0] -eq $mockFirstServer)
                {
                    return $mockFirstObject
                }

                return $mockNewObject
            }
        }

        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockFirstObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockFirstServer, 'Sales')
            $mockNewObject = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockNextServer, 'Sales')

            foreach ($mockObject in @($mockFirstObject, $mockNewObject))
            {
                Add-Member -InputObject $mockObject -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockObject -MemberType ScriptMethod -Name Create -Force -Value {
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
            $mockResult = @($mockServers | New-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstObject
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockNewObject
            $mockFirstObject.MockWrites | Should-Be 1
            $mockNewObject.MockWrites | Should-Be 1
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' -and $ArgumentList[0] -eq $mockServer
            }
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' -and $ArgumentList[0] -eq $mockNextServer
            }
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | New-SqlDscRole -Name 'Sales' -Refresh -Force -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstObject
            $mockFirstObject.MockWrites | Should-Be 1
            $mockNewObject.MockWrites | Should-Be 0
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.ServerRole' -and $ArgumentList[0] -eq $mockServer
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

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'New-SqlDscRole').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscRole'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-Name] <String> [[-Owner] <String>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'New-SqlDscRole'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('ServerObject')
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
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscRole').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscRole').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.ServerRole')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
