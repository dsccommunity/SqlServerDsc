[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscServerPermission' -Tag 'Public' {
    Context 'When the server alone is specified' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                throw 'Server-wide enumeration must skip login lookup'
            }

            Mock -CommandName Test-SqlDscIsRole -MockWith {
                throw 'Server-wide enumeration must skip role lookup'
            }
        }

        It 'Should return all explicit assignments from one server-wide read' {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerObject.MockEnumAllServerPermissionsResult = @(
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                    Grantee         = 'SalesLogin'
                    PermissionState = 'Grant'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{ ConnectSql = $true }
                }
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                    Grantee         = 'ReportingRole'
                    PermissionState = 'GrantWithGrant'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{ ViewServerState = $true }
                }
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                    Grantee         = 'SalesLogin'
                    PermissionState = 'Deny'
                    PermissionType  = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{ AlterAnyEndpoint = $true }
                }
            )

            $mockResult = @(Get-SqlDscServerPermission -ServerObject $mockServerObject -ErrorAction 'Stop')

            Should-BeCollection -Actual $mockResult -Expected $mockServerObject.MockEnumAllServerPermissionsResult
            $mockServerObject.MockEnumAllServerPermissionsCallCount | Should-Be 1
            Should-NotInvoke -CommandName Test-SqlDscIsLogin
            Should-NotInvoke -CommandName Test-SqlDscIsRole
        }

        It 'Should emit no records for a successful empty read' {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $mockResult = @(Get-SqlDscServerPermission -ServerObject $mockServerObject -ErrorAction 'Stop')

            $mockResult | Should-BeCollection -Count 0
            $mockServerObject.MockEnumAllServerPermissionsCallCount | Should-Be 1
        }
    }

    Context 'When the server has no explicit instance address' {
        It 'Should reject a blank address before reading any assignments' {
            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new(' ')
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)

            $null = { Get-SqlDscServerPermission -ServerObject $mockServerObject } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSDSP0002,Get-SqlDscServerPermission'

            $mockServerObject.MockEnumAllServerPermissionsCallCount | Should-Be 0
        }
    }

    Context 'When reading permissions from multiple servers in one pipeline' {
        It 'Should return records from both servers in input order' {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstAssignment = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                Grantee         = 'SalesLogin'
                PermissionState = 'Grant'
                PermissionType  = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{ ViewServerState = $true }
            }
            $mockFirstServer.MockEnumAllServerPermissionsResult = @($mockFirstAssignment)

            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondAssignment = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                Grantee         = 'SalesLogin'
                PermissionState = 'Deny'
                PermissionType  = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{ ViewServerState = $true }
            }
            $mockSecondServer.MockEnumAllServerPermissionsResult = @($mockSecondAssignment)

            $mockResult = @($mockFirstServer, $mockSecondServer) | Get-SqlDscServerPermission -ErrorAction 'Stop'

            Should-BeCollection -Actual $mockResult -Expected @($mockFirstAssignment, $mockSecondAssignment)
            $mockFirstServer.MockEnumAllServerPermissionsCallCount | Should-Be 1
            $mockSecondServer.MockEnumAllServerPermissionsCallCount | Should-Be 1
        }
    }

    Context 'When server-wide enumeration fails' {
        It 'Should terminate the pipeline and preserve the original exception' {
            $mockFailedServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockException = [System.InvalidOperationException]::new('Server permission enumeration failed.')
            $mockFailedServer.MockEnumAllServerPermissionsException = $mockException
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $mockError = {
                @($mockFailedServer, $mockNextServer) | Get-SqlDscServerPermission -ErrorAction 'SilentlyContinue'
            } | Should-Throw -AllowNonTerminatingError

            $mockError.Exception.InnerException | Should-Be $mockException
            $mockFailedServer.MockEnumAllServerPermissionsCallCount | Should-Be 1
            $mockNextServer.MockEnumAllServerPermissionsCallCount | Should-Be 0
        }
    }

    Context 'When Test-SqlDscIsLogin fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscServerPermission -ServerObject $mockServer -Name 'Sales' -PrincipalType 'Login' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When Test-SqlDscIsRole fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Test-SqlDscIsRole -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscServerPermission -ServerObject $mockServer -Name 'Sales' -PrincipalType 'Role' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the principal does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $false
            }

            Mock -CommandName Test-SqlDscIsRole -MockWith {
                return $false
            }
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.ServerPermission_MissingPrincipal
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'UnknownUser' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'UnknownUser', 'MockInstance')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'UnknownUser' -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When the principal is a login' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $SqlServerLogin
                    )

                    $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            ConnectSql = $true
                        }
                        PermissionState = 'Grant'
                    }

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            AlterAnyAvailabilityGroup = $true
                        }
                        PermissionState = 'Grant'
                    }

                    return $mockEnumServerPermissions
                } -PassThru -Force

            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $true
            }

            Mock -CommandName Test-SqlDscIsRole -MockWith {
                return $false
            }
        }

        It 'Should return the correct values' {
            $mockResult = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'Zebes\SamusAran' -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 2

            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ConnectSql | Should-BeTrue
            $mockResult[0].PermissionType.AlterAnyAvailabilityGroup | Should-BeFalse

            $mockResult[1].PermissionState | Should-Be 'Grant'
            $mockResult[1].PermissionType.ConnectSql | Should-BeFalse
            $mockResult[1].PermissionType.AlterAnyAvailabilityGroup | Should-BeTrue
        }

        Context 'When passing ServerObject over the pipeline' {
            It 'Should return the correct values' {
                $mockResult = $mockServerObject | Get-SqlDscServerPermission -Name 'Zebes\SamusAran' -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 2

                $mockResult[0].PermissionState | Should-Be 'Grant'
                $mockResult[0].PermissionType.ConnectSql | Should-BeTrue
                $mockResult[0].PermissionType.AlterAnyAvailabilityGroup | Should-BeFalse

                $mockResult[1].PermissionState | Should-Be 'Grant'
                $mockResult[1].PermissionType.ConnectSql | Should-BeFalse
                $mockResult[1].PermissionType.AlterAnyAvailabilityGroup | Should-BeTrue
            }
        }
    }

    Context 'When the principal is a server role' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $SqlServerRole
                    )

                    $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            ViewServerState = $true
                        }
                        PermissionState = 'Grant'
                    }

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            ControlServer = $true
                        }
                        PermissionState = 'Grant'
                    }

                    return $mockEnumServerPermissions
                } -PassThru -Force

            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $false
            }

            Mock -CommandName Test-SqlDscIsRole -MockWith {
                return $true
            }
        }

        It 'Should return the correct values for a server role' {
            $mockResult = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'MyCustomRole' -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 2

            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ViewServerState | Should-BeTrue
            $mockResult[0].PermissionType.ControlServer | Should-BeFalse

            $mockResult[1].PermissionState | Should-Be 'Grant'
            $mockResult[1].PermissionType.ViewServerState | Should-BeFalse
            $mockResult[1].PermissionType.ControlServer | Should-BeTrue
        }

        Context 'When passing ServerObject over the pipeline' {
            It 'Should return the correct values for a server role' {
                $mockResult = $mockServerObject | Get-SqlDscServerPermission -Name 'MyCustomRole' -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 2

                $mockResult[0].PermissionState | Should-Be 'Grant'
                $mockResult[0].PermissionType.ViewServerState | Should-BeTrue
                $mockResult[0].PermissionType.ControlServer | Should-BeFalse

                $mockResult[1].PermissionState | Should-Be 'Grant'
                $mockResult[1].PermissionType.ViewServerState | Should-BeFalse
                $mockResult[1].PermissionType.ControlServer | Should-BeTrue
            }
        }
    }

    Context 'When verifying function calls' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                    return @()
                } -PassThru -Force
        }

        Context 'When no PrincipalType is specified' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }
            }

            It 'Should call both Test-SqlDscIsLogin and Test-SqlDscIsRole' {
                $null = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestPrincipal' -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1

                Should-Invoke -CommandName Test-SqlDscIsRole -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1
            }
        }

        Context 'When no PrincipalType is specified and login is not found' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $false
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $true
                }
            }

            It 'Should call both Test-SqlDscIsLogin and Test-SqlDscIsRole' {
                $null = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestPrincipal' -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1

                Should-Invoke -CommandName Test-SqlDscIsRole -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1
            }
        }

        Context 'When PrincipalType is Login' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }
            }

            It 'Should only call Test-SqlDscIsLogin' {
                $null = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestPrincipal' -PrincipalType 'Login' -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1

                Should-Invoke -CommandName Test-SqlDscIsRole -Exactly -Times 0
            }
        }

        Context 'When PrincipalType is Role' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $false
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $true
                }
            }

            It 'Should only call Test-SqlDscIsRole' {
                $null = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestPrincipal' -PrincipalType 'Role' -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Times 0

                Should-Invoke -CommandName Test-SqlDscIsRole -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1
            }
        }

        Context 'When PrincipalType is both Login and Role' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }
            }

            It 'Should call both Test-SqlDscIsLogin and Test-SqlDscIsRole when both types are specified' {
                $null = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestPrincipal' -PrincipalType 'Login', 'Role' -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1

                Should-Invoke -CommandName Test-SqlDscIsRole -Exactly -ParameterFilter {
                    $ServerObject.Equals($mockServerObject) -and $Name -eq 'TestPrincipal'
                } -Times 1
            }
        }
    }

    Context 'When using PrincipalType parameter' {
        Context 'When PrincipalType is Login and principal is a login' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                        param
                        (
                            [Parameter()]
                            [System.String]
                            $SqlServerLogin
                        )

                        $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                        $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                            PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                                ConnectSql = $true
                            }
                            PermissionState = 'Grant'
                        }

                        return $mockEnumServerPermissions
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }
            }

            It 'Should return the correct values when specifying PrincipalType as Login' {
                $mockResult = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestLogin' -PrincipalType 'Login' -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 1
                $mockResult[0].PermissionState | Should-Be 'Grant'
                $mockResult[0].PermissionType.ConnectSql | Should-BeTrue
            }
        }

        Context 'When PrincipalType is Role and principal is a role' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                        param
                        (
                            [Parameter()]
                            [System.String]
                            $SqlServerRole
                        )

                        $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                        $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                            PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                                ViewServerState = $true
                            }
                            PermissionState = 'Grant'
                        }

                        return $mockEnumServerPermissions
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $false
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $true
                }
            }

            It 'Should return the correct values when specifying PrincipalType as Role' {
                $mockResult = Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'TestRole' -PrincipalType 'Role' -ErrorAction 'Stop'

                $mockResult | Should-BeCollection -Count 1
                $mockResult[0].PermissionState | Should-Be 'Grant'
                $mockResult[0].PermissionType.ViewServerState | Should-BeTrue
            }
        }

        Context 'When PrincipalType is Login but principal is not a login' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject.InstanceName = 'MockInstance'

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $false
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }

                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.ServerPermission_MissingPrincipal
                }
            }

            It 'Should throw an error when principal is not found as login' {
                $null = { Get-SqlDscServerPermission -ServerObject $mockServerObject -Name 'NotALogin' -PrincipalType 'Login' -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'NotALogin', 'MockInstance')
            }
        }
    }

    Context 'When using Login parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $SqlServerLogin
                    )

                    $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            ConnectSql = $true
                        }
                        PermissionState = 'Grant'
                    }

                    return $mockEnumServerPermissions
                } -PassThru -Force

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestLogin'
        }

        It 'Should return the correct values when using Login object' {
            $mockResult = Get-SqlDscServerPermission -Login $mockLoginObject -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 1
            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ConnectSql | Should-BeTrue
        }

        It 'Should accept Login from pipeline' {
            $mockResult = $mockLoginObject | Get-SqlDscServerPermission -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 1
            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ConnectSql | Should-BeTrue
        }
    }

    Context 'When using ServerRole parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptMethod' -Name 'EnumServerPermissions' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $SqlServerRole
                    )

                    $mockEnumServerPermissions = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                    $mockEnumServerPermissions += [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo] @{
                        PermissionType  =  [Microsoft.SqlServer.Management.Smo.ServerPermissionSet] @{
                            ViewServerState = $true
                        }
                        PermissionState = 'Grant'
                    }

                    return $mockEnumServerPermissions
                } -PassThru -Force

            $mockServerRoleObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'
        }

        It 'Should return the correct values when using ServerRole object' {
            $mockResult = Get-SqlDscServerPermission -ServerRole $mockServerRoleObject -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 1
            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ViewServerState | Should-BeTrue
        }

        It 'Should accept ServerRole from pipeline' {
            $mockResult = $mockServerRoleObject | Get-SqlDscServerPermission -ErrorAction 'Stop'

            $mockResult | Should-BeCollection -Count 1
            $mockResult[0].PermissionState | Should-Be 'Grant'
            $mockResult[0].PermissionType.ViewServerState | Should-BeTrue
        }
    }

    Context 'When validating parameters' {
        It 'Should have exactly four parameter sets' {
            (Get-Command -Name 'Get-SqlDscServerPermission').ParameterSets.Count | Should-Be 4
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscServerPermission'
                MockParameterSetName   = 'AllPrincipals'
                MockExpectedParameters = '-ServerObject <Server> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerPermission'
                MockParameterSetName   = 'ByName'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-PrincipalType <string[]>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerPermission'
                MockParameterSetName   = 'Login'
                MockExpectedParameters = '-Login <Login> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerPermission'
                MockParameterSetName   = 'ServerRole'
                MockExpectedParameters = '-ServerRole <ServerRole> [<CommonParameters>]'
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

        It 'Should use AllPrincipals as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscServerPermission').DefaultParameterSet | Should-Be 'AllPrincipals'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscServerPermission'
                MockParameterSetName           = 'AllPrincipals'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscServerPermission'
                MockParameterSetName           = 'ByName'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscServerPermission'
                MockParameterSetName           = 'Login'
                MockExpectedPipelineParameters = @('Login')
            }
            @{
                MockCommandName                = 'Get-SqlDscServerPermission'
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

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-SqlDscServerPermission'
                MockParameterName  = 'PrincipalType'
                MockExpectedValues = @('Login', 'Role')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscServerPermission').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
