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

        It 'Should report the read failure with no output or changes' {
            $mockResult = @(Set-SqlDscServerPermission @permissionParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.InnerException |
                Should-HaveType ([Microsoft.SqlServer.Management.Smo.FailedOperationException])
            $mockResult[0].Exception.InnerException.Message | Should-Be $mockFailureMessage
            Should-NotInvoke -CommandName Grant-SqlDscServerPermission
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should report the read failure with ErrorAction Stop' {
            $mockPermissionOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Set-SqlDscServerPermission @permissionParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockPermissionOutput.Add($_) }
            } | Should-Throw

            $mockError.Exception.InnerException | Should-HaveType ([Microsoft.SqlServer.Management.Smo.FailedOperationException])
            $mockError.Exception.GetBaseException().Message | Should-Be $mockFailureMessage
            $mockPermissionOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Grant-SqlDscServerPermission
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should grant only to the first and third principals with ErrorAction Continue' {
            $mockFirstPrincipal = $PrincipalType::new($mockServer, 'Writer')
            $mockThirdPrincipal = $PrincipalType::new($mockServer, 'Reader')
            $mockPrincipals = @($mockFirstPrincipal, $mockPrincipal, $mockThirdPrincipal)

            $mockResult = @($mockPrincipals | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.InnerException.Message | Should-Be $mockFailureMessage
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Login.Name -eq 'Writer' -or $ServerRole.Name -eq 'Writer') -and $Permission -contains 'ConnectSql'
            }
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Login.Name -eq 'Reader' -or $ServerRole.Name -eq 'Reader') -and $Permission -contains 'ConnectSql'
            }
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should skip the third principal with ErrorAction Stop' {
            $mockFirstPrincipal = $PrincipalType::new($mockServer, 'Writer')
            $mockThirdPrincipal = $PrincipalType::new($mockServer, 'Reader')
            $mockPrincipals = @($mockFirstPrincipal, $mockPrincipal, $mockThirdPrincipal)

            $mockError = {
                $mockPrincipals | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.Exception.InnerException.Message | Should-Be $mockFailureMessage
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Login.Name -eq 'Writer' -or $ServerRole.Name -eq 'Writer') -and $Permission -contains 'ConnectSql'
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

        It 'Should grant only to the first and third principals with ErrorAction Continue' {
            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Writer')
            $mockPrincipals = @($mockFirstLogin, $mockLogin, $mockOtherLogin)

            $mockResult = @($mockPrincipals | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Permission conversion failed'
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                $Login.Name -eq 'Writer' -and $Permission -contains 'ConnectSql'
            }
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                $Login.Name -eq 'Reader' -and $Permission -contains 'ConnectSql'
            }
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should skip the third principal with ErrorAction Stop' {
            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Writer')
            $mockPrincipals = @($mockFirstLogin, $mockLogin, $mockOtherLogin)

            $null = {
                $mockPrincipals | Set-SqlDscServerPermission -Grant 'ConnectSql' -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Permission conversion failed'

            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                $Login.Name -eq 'Writer' -and $Permission -contains 'ConnectSql'
            }
            Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
        }
    }

    Context 'When reconciling multiple permission states' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Operator')
            $mockCurrentPermission = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
            $mockCurrentPermission.PermissionState = 'Grant'
            $mockCurrentPermission.PermissionType.ControlServer = $true
            $permissionParameters = @{
                Grant          = 'ConnectSql'
                GrantWithGrant = 'AlterAnyEndpoint'
                Deny           = 'ViewServerState'
                Force          = $true
            }
            $orderedPermissions = @('ControlServer', 'ConnectSql', 'AlterAnyEndpoint', 'ViewServerState')
            $mockMutations = [System.Collections.Generic.List[string]]::new()
            $recordMutation = {
                $mockMutations.Add("$($Login.Name)$($ServerRole.Name) $Permission")
            }

            Mock -CommandName Get-SqlDscServerPermission -MockWith { return $mockCurrentPermission }
            Mock -CommandName Revoke-SqlDscServerPermission -MockWith $recordMutation
            Mock -CommandName Grant-SqlDscServerPermission -MockWith $recordMutation
            Mock -CommandName Deny-SqlDscServerPermission -MockWith $recordMutation
        }

        BeforeEach {
            $mockMutations.Clear()
        }

        Context 'When all operations succeed' {
            It 'Should revoke before granting, granting with grant option, and denying' {
                Set-SqlDscServerPermission -Login $mockLogin @permissionParameters

                $mockMutations | Should-BeCollection @(
                    'Operator ControlServer'
                    'Operator ConnectSql'
                    'Operator AlterAnyEndpoint'
                    'Operator ViewServerState'
                )
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Permission -contains 'ControlServer' -and -not $WithGrant
                }
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and -not $WithGrant
                }
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Permission -contains 'AlterAnyEndpoint' -and $WithGrant
                }
                Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Permission -contains 'ViewServerState'
                }
            }
        }

        Context 'When the current permissions match the requested state' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    $desiredState = @{
                        Grant          = 'ConnectSql'
                        GrantWithGrant = 'AlterAnyEndpoint'
                        Deny           = 'ViewServerState'
                    }

                    foreach ($state in $desiredState.Keys)
                    {
                        $permissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                        $permissionInfo.PermissionState = $state
                        $permissionInfo.PermissionType.($desiredState[$state]) = $true
                        $permissionInfo
                    }
                }
            }

            It 'Should make no changes' {
                Set-SqlDscServerPermission -Login $mockLogin @permissionParameters

                Should-NotInvoke -CommandName Revoke-SqlDscServerPermission
                Should-NotInvoke -CommandName Grant-SqlDscServerPermission
                Should-NotInvoke -CommandName Deny-SqlDscServerPermission
            }
        }

        BeforeDiscovery {
            $mutationFailureCases = @(
                @{
                    Operation         = 'revoke'
                    MutationCommand   = 'Revoke-SqlDscServerPermission'
                    FailedPermission  = 'ControlServer'
                    ErrorId           = 'RSDSP0001'
                    PrincipalType     = [Microsoft.SqlServer.Management.Smo.Login]
                    NonTerminating    = $false
                }
                @{
                    Operation         = 'grant'
                    MutationCommand   = 'Grant-SqlDscServerPermission'
                    FailedPermission  = 'ConnectSql'
                    ErrorId           = 'GSDSP0001'
                    PrincipalType     = [Microsoft.SqlServer.Management.Smo.Login]
                    NonTerminating    = $true
                }
                @{
                    Operation         = 'grant with grant option'
                    MutationCommand   = 'Grant-SqlDscServerPermission'
                    FailedPermission  = 'AlterAnyEndpoint'
                    ErrorId           = 'GSDSP0001'
                    PrincipalType     = [Microsoft.SqlServer.Management.Smo.ServerRole]
                    NonTerminating    = $false
                }
                @{
                    Operation         = 'deny'
                    MutationCommand   = 'Deny-SqlDscServerPermission'
                    FailedPermission  = 'ViewServerState'
                    ErrorId           = 'DSDSP0001'
                    PrincipalType     = [Microsoft.SqlServer.Management.Smo.ServerRole]
                    NonTerminating    = $true
                }
            )
        }

        Context 'When the <Operation> mutation fails' -ForEach $mutationFailureCases {
            BeforeAll {
                $principals = @(
                    $PrincipalType::new($mockServer, 'Writer')
                    $PrincipalType::new($mockServer, 'Operator')
                    $PrincipalType::new($mockServer, 'Reader')
                )
                $mockCause = [System.UnauthorizedAccessException]::new('Permission mutation failed')
                $mockException = [System.InvalidOperationException]::new('Unable to change permission', $mockCause)
                $mockFailure = [System.Management.Automation.ErrorRecord]::new(
                    $mockException, $ErrorId, 'InvalidOperation', 'Operator'
                )
                $lastPermissionIndex = [System.Array]::IndexOf($orderedPermissions, $FailedPermission)
                $operatorMutations = @($orderedPermissions[0..$lastPermissionIndex] |
                    ForEach-Object -Process { "Operator $_" })
                $mockWriterMutations = $orderedPermissions | ForEach-Object -Process { "Writer $_" }
                $readerMutations = $orderedPermissions | ForEach-Object -Process { "Reader $_" }

                Mock -CommandName $MutationCommand -ParameterFilter {
                    ($Login.Name -eq 'Operator' -or $ServerRole.Name -eq 'Operator') -and $Permission -contains $FailedPermission
                } -MockWith {
                    $mockMutations.Add("Operator $Permission")

                    if ($NonTerminating)
                    {
                        # Make Write-Error honor the error action passed to the mocked command.
                        if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                        {
                            $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                        }

                        Write-Error -ErrorRecord $mockFailure
                        return
                    }

                    throw $mockFailure
                }
            }

            It 'Should apply all changes to the first and third principals only' {
                $mockResult = @($principals | Set-SqlDscServerPermission @permissionParameters -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 1
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                ($mockResult[0].FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
                $mockResult[0].TargetObject | Should-Be 'Operator'
                $mockResult[0].Exception.InnerException | Should-BeSame $mockCause
                $mockMutations | Should-BeCollection ($mockWriterMutations + $operatorMutations + $readerMutations)
            }

            It 'Should skip remaining changes and the third principal with ErrorAction Stop' {
                $mockError = {
                    $principals | Set-SqlDscServerPermission @permissionParameters -ErrorAction 'Stop'
                } | Should-Throw -ExceptionType ([System.InvalidOperationException])

                ($mockError.FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
                $mockError.TargetObject | Should-Be 'Operator'
                $mockError.Exception.InnerException | Should-BeSame $mockCause
                $mockMutations | Should-BeCollection ($mockWriterMutations + $operatorMutations)
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscServerPermission').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscServerPermission'
                MockParameterSetName   = 'Login'
                MockExpectedParameters = '-Login <Login> [-Grant <SqlServerPermission[]>] [-GrantWithGrant <SqlServerPermission[]>] [-Deny <SqlServerPermission[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscServerPermission'
                MockParameterSetName   = 'ServerRole'
                MockExpectedParameters = '-ServerRole <ServerRole> [-Grant <SqlServerPermission[]>] [-GrantWithGrant <SqlServerPermission[]>] [-Deny <SqlServerPermission[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Set-SqlDscServerPermission'
                MockParameterSetName           = 'Login'
                MockExpectedPipelineParameters = @('Login')
            }
            @{
                MockCommandName                = 'Set-SqlDscServerPermission'
                MockParameterSetName           = 'ServerRole'
                MockExpectedPipelineParameters = @('ServerRole')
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
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscServerPermission').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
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
