[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscServerPermission' -Tag 'Public' {
    BeforeDiscovery {
        $principalCases = @(
            @{
                PrincipalParameter = 'Login'
                PrincipalType      = [Microsoft.SqlServer.Management.Smo.Login]
            }
            @{
                PrincipalParameter = 'ServerRole'
                PrincipalType      = [Microsoft.SqlServer.Management.Smo.ServerRole]
            }
        )
    }

    Context 'When reading current permissions fails for a <PrincipalParameter>' -ForEach $principalCases {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockPrincipal = $PrincipalType::new($mockServer, 'Operator')
            $mockFailureMessage = 'Permission read failed'
            $mockServer.MockEnumServerPermissionsExceptions[$mockPrincipal.Name] =
                [Microsoft.SqlServer.Management.Smo.FailedOperationException]::new($mockFailureMessage)

            $permissionParameters = @{
                $PrincipalParameter = $mockPrincipal
                Grant               = 'ConnectSql'
                Deny                = 'ViewAnyDatabase'
                Force               = $true
            }

            Mock -CommandName Grant-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission
            Mock -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should report the read failure and allow the caller to continue with no output or changes' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Set-SqlDscServerPermission @permissionParameters }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.InnerException |
                Should-HaveType ([Microsoft.SqlServer.Management.Smo.FailedOperationException])
            $result.Errors[0].Exception.InnerException.Message | Should-Be $mockFailureMessage
            $result.Continued | Should-BeTrue
            Should-NotInvoke -CommandName Grant-SqlDscServerPermission
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should let a typed catch handle the read failure with ErrorAction Stop' {
            $permissionError = $null
            $permissionOutput = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                Set-SqlDscServerPermission @permissionParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $permissionOutput.Add($_) }
                $callerContinued = $true
            }
            catch [Microsoft.SqlServer.Management.Smo.FailedOperationException]
            {
                $permissionError = $_
            }

            $permissionError.Exception.GetBaseException().Message | Should-Be $mockFailureMessage
            $permissionOutput.Count | Should-Be 0
            $callerContinued | Should-BeFalse
            Should-NotInvoke -CommandName Grant-SqlDscServerPermission
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should grant the requested permission only to the next principal after its successful empty read' {
            $mockOtherPrincipal = $PrincipalType::new($mockServer, 'Reader')
            $principals = @($mockPrincipal, $mockOtherPrincipal)

            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $principals | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force
            }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.InnerException.Message | Should-Be $mockFailureMessage
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Login.Name -eq 'Reader' -or $ServerRole.Name -eq 'Reader') -and $Permission -contains 'ConnectSql'
            }
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }
    }

    Context 'When converting permissions fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Operator')
            $mockOtherLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Reader')

            Mock -CommandName Get-SqlDscServerPermission
            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                return [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
            } -ParameterFilter { $Login.Name -eq 'Operator' }
            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                throw 'Permission conversion failed'
            }
            Mock -CommandName Grant-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission
            Mock -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should skip changes for the affected login and reconcile the next login' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                @($mockLogin, $mockOtherLogin) | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force
            }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.Message | Should-Be 'Permission conversion failed'
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                $Login.Name -eq 'Reader' -and $Permission -contains 'ConnectSql'
            }
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should propagate the failure with ErrorAction Stop' {
            $null = { Set-SqlDscServerPermission -Login $mockLogin -Grant 'ConnectSql' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage 'Permission conversion failed'

            Should-NotInvoke -CommandName Grant-SqlDscServerPermission
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }
    }

    Context 'When denying a permission fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Operator')
            Mock -CommandName Get-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscServerPermission -Login $mockLogin -Deny 'ViewAnyDatabase' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'Login'
                ExpectedParameters = '-Login <Login> [-Grant <SqlServerPermission[]>] [-GrantWithGrant <SqlServerPermission[]>] [-Deny <SqlServerPermission[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'ServerRole'
                ExpectedParameters = '-ServerRole <ServerRole> [-Grant <SqlServerPermission[]>] [-GrantWithGrant <SqlServerPermission[]>] [-Deny <SqlServerPermission[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscServerPermission').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When validating parameter properties' {
        It 'Should have Login as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscServerPermission').Parameters['Login']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ServerRole as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscServerPermission').Parameters['ServerRole']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Grant parameter not accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscServerPermission').Parameters['Grant']

            $parameterInfo.Attributes.ValueFromPipeline | Should-BeFalse
        }

        It 'Should have GrantWithGrant parameter not accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscServerPermission').Parameters['GrantWithGrant']

            $parameterInfo.Attributes.ValueFromPipeline | Should-BeFalse
        }

        It 'Should have Deny parameter not accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscServerPermission').Parameters['Deny']

            $parameterInfo.Attributes.ValueFromPipeline | Should-BeFalse
        }
    }

    Context 'When using parameter WhatIf' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

            Mock -CommandName Get-SqlDscServerPermission
            Mock -CommandName Grant-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission
            Mock -CommandName Revoke-SqlDscServerPermission
            Mock -CommandName ConvertTo-SqlDscServerPermission
        }

        It 'Should not call any permission commands' {
            Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql' -WhatIf

            Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -Scope It -Times 0
        }
    }

    Context 'When setting permissions for a login' {
        Context 'When no current permissions exist' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $null
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should grant the specified permissions' {
                Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql', 'ViewServerState' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and $Permission -contains 'ViewServerState'
                } -Scope It -Times 1
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -Scope It -Times 0
            }

            It 'Should deny the specified permissions' {
                Set-SqlDscServerPermission -Login $mockLoginObject -Deny 'ViewAnyDatabase' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDatabase'
                } -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -Scope It -Times 0
            }

            It 'Should grant with grant option the specified permissions' {
                Set-SqlDscServerPermission -Login $mockLoginObject -GrantWithGrant 'AlterAnyDatabase' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyDatabase' -and $WithGrant -eq $true
                } -Scope It -Times 1
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -Scope It -Times 0
            }
        }

        Context 'When current permissions exist and need to be revoked' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

                # Create mock ServerPermissionInfo objects
                $mockServerPermissionInfo = @(
                    New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                )

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $mockServerPermissionInfo
                }

                # Mock ConvertTo-SqlDscServerPermission to return the permissions we want
                Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                    return InModuleScope -ScriptBlock {
                        @(
                            [ServerPermission]@{
                                State      = 'Grant'
                                Permission = @('ConnectSql', 'ViewServerState')
                            }
                            [ServerPermission]@{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission]@{
                                State      = 'Deny'
                                Permission = @('ViewAnyDatabase')
                            }
                        )
                    }
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should revoke unwanted permissions and grant new ones' {
                # Desired: Grant only ConnectSql (ViewServerState should be revoked)
                Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql' -Deny @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke ViewServerState (was granted, no longer desired)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewServerState'
                } -Scope It -Times 1

                # Should revoke ViewAnyDatabase (was denied, no longer desired)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDatabase'
                } -Scope It -Times 1

                # ConnectSql is already granted, so no Grant call needed
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 0
            }

            It 'Should add new permissions while keeping existing ones' {
                # Desired: Grant ConnectSql, ViewServerState, AlterAnyDatabase
                Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql', 'ViewServerState', 'AlterAnyDatabase' -Deny @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should grant AlterAnyDatabase (new)
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyDatabase'
                } -Scope It -Times 1

                # Should revoke ViewAnyDatabase (was denied, no longer desired)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDatabase'
                } -Scope It -Times 1
            }
        }

        Context 'When using pipeline input' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $null
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should accept Login object from pipeline' {
                $mockLoginObject | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 1
            }
        }

        Context 'When revoking all permissions using empty arrays' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

                # Create mock ServerPermissionInfo objects
                $mockServerPermissionInfo = @(
                    New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                )

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $mockServerPermissionInfo
                }

                Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                    return InModuleScope -ScriptBlock {
                        @(
                            [ServerPermission]@{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission]@{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission]@{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should revoke all permissions when empty Grant array is specified' {
                Set-SqlDscServerPermission -Login $mockLoginObject -Grant @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke ConnectSql
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql'
                } -Scope It -Times 1

                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 0
            }
        }

        Context 'When revoking only specific permission categories while preserving others' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

                # Create mock ServerPermissionInfo objects
                $mockServerPermissionInfo = @(
                    New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                )

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $mockServerPermissionInfo
                }

                Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                    return InModuleScope -ScriptBlock {
                        @(
                            [ServerPermission]@{
                                State      = 'Grant'
                                Permission = @('ViewServerState')
                            }
                            [ServerPermission]@{
                                State      = 'GrantWithGrant'
                                Permission = @('CreateAnyDatabase')
                            }
                            [ServerPermission]@{
                                State      = 'Deny'
                                Permission = @('ViewAnyDefinition')
                            }
                        )
                    }
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should revoke only Grant permissions when only Grant parameter is specified' {
                # Specify only Grant parameter with empty array - should revoke Grant permissions only
                Set-SqlDscServerPermission -Login $mockLoginObject -Grant @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke ViewServerState (Grant permission)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewServerState' -and -not $WithGrant
                } -Scope It -Times 1

                # Should NOT revoke GrantWithGrant or Deny permissions
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'CreateAnyDatabase'
                } -Scope It -Times 0

                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDefinition'
                } -Scope It -Times 0
            }

            It 'Should revoke only GrantWithGrant permissions when only GrantWithGrant parameter is specified' {
                # Specify only GrantWithGrant parameter with empty array
                Set-SqlDscServerPermission -Login $mockLoginObject -GrantWithGrant @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke CreateAnyDatabase (GrantWithGrant permission)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'CreateAnyDatabase' -and $WithGrant -eq $true
                } -Scope It -Times 1

                # Should NOT revoke Grant or Deny permissions
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewServerState'
                } -Scope It -Times 0

                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDefinition'
                } -Scope It -Times 0
            }

            It 'Should revoke only Deny permissions when only Deny parameter is specified' {
                # Specify only Deny parameter with empty array
                Set-SqlDscServerPermission -Login $mockLoginObject -Deny @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke ViewAnyDefinition (Deny permission)
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewAnyDefinition' -and -not $WithGrant
                } -Scope It -Times 1

                # Should NOT revoke Grant or GrantWithGrant permissions
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewServerState'
                } -Scope It -Times 0

                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'CreateAnyDatabase'
                } -Scope It -Times 0
            }
        }
    }

    Context 'When setting permissions for a server role' {
        Context 'When no current permissions exist' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockServerRoleObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'MyServerRole')

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $null
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should grant the specified permissions to the role' {
                Set-SqlDscServerPermission -ServerRole $mockServerRoleObject -Grant 'AlterAnyDatabase' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyDatabase'
                } -Scope It -Times 1
            }
        }

        Context 'When using pipeline input' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockServerRoleObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'MyServerRole')

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $null
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should accept ServerRole object from pipeline' {
                $mockServerRoleObject | Set-SqlDscServerPermission -Grant 'AlterAnyDatabase' -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 1
            }
        }

        Context 'When revoking permissions' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                $mockServerRoleObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'MyServerRole')

                # Create mock ServerPermissionInfo objects
                $mockServerPermissionInfo = @(
                    New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                )

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return $mockServerPermissionInfo
                }

                Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                    return InModuleScope -ScriptBlock {
                        @(
                            [ServerPermission]@{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission]@{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission]@{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should revoke all permissions when empty Grant array is specified' {
                Set-SqlDscServerPermission -ServerRole $mockServerRoleObject -Grant @() -Force

                Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

                # Should revoke ConnectSql
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql'
                } -Scope It -Times 1

                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When setting multiple permission states at once' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                return $null
            }

            Mock -CommandName Grant-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission
            Mock -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should grant, grant with grant, and deny the specified permissions' {
            Set-SqlDscServerPermission -Login $mockLoginObject `
                -Grant 'ConnectSql' `
                -GrantWithGrant 'AlterAnyDatabase' `
                -Deny 'ViewAnyDatabase' `
                -Force

            Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1

            # Should grant ConnectSql
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                $Permission -contains 'ConnectSql' -and -not $WithGrant
            } -Scope It -Times 1

            # Should grant AlterAnyDatabase with grant
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                $Permission -contains 'AlterAnyDatabase' -and $WithGrant -eq $true
            } -Scope It -Times 1

            # Should deny ViewAnyDatabase
            Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -ParameterFilter {
                $Permission -contains 'ViewAnyDatabase'
            } -Scope It -Times 1
        }
    }

    Context 'When using parameter Force' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                return $null
            }

            Mock -CommandName Grant-SqlDscServerPermission
        }

        It 'Should not prompt for confirmation when Force is specified' {
            # This test verifies that Force parameter works by ensuring the operation completes
            Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql' -Force

            Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 1
        }
    }

    Context 'When using parameter Confirm with value $false' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @($mockServerObject, 'DOMAIN\MyLogin')

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                return $null
            }

            Mock -CommandName Grant-SqlDscServerPermission
        }

        It 'Should not prompt for confirmation when Confirm is $false' {
            Set-SqlDscServerPermission -Login $mockLoginObject -Grant 'ConnectSql' -Confirm:$false

            Should-Invoke -CommandName Get-SqlDscServerPermission -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Scope It -Times 1
        }
    }
}
