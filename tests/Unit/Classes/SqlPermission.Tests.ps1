<#
    .SYNOPSIS
        Unit test for SqlPermission DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlPermission' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = [SqlPermission]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockInstance = [SqlPermission]::new()
                $mockInstance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockInstance = [SqlPermission]::new()
                $mockInstance.GetType().Name | Should-Be 'SqlPermission'
            }
        }
    }
}

Describe 'SqlPermission\Get()' -Tag 'Get' {
    Context 'When the server principal is missing' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            }
        }

        It 'Should report a missing prerequisite instead of returning empty permissions' {
            InModuleScope -ScriptBlock {
                $mockInstance = [SqlPermission] @{
                    Name                = 'MockUserName'
                    InstanceName        = 'NamedInstance'
                    PermissionToInclude = @(
                        [ServerPermission] @{
                            State      = 'Grant'
                            Permission = @('ConnectSql')
                        }
                    )
                }

                $expectedMessage = $mockInstance.localizedData.NameIsMissing -f 'MockUserName', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockInstance.Get() } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $failure.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the desired permission exist' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('ConnectSql')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        } -PassThru
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy
                    $currentState.Reasons | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-Be 'ConnectSql'
                }
            }
        }

        Context 'When the desired permission exist and using parameter Credential' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Credential   = [System.Management.Automation.PSCredential]::new(
                            'MyCredentialUserName',
                            [SecureString]::new()
                        )
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Credential = $this.Credential
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('ConnectSql')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        } -PassThru
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])

                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-Be 'ConnectSql'

                    $currentState.Reasons | Should-BeFalsy
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the desired permission exist' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('ConnectSql', 'AlterAnyEndpoint')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        } -PassThru
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-ContainCollection 'ConnectSql'
                    $currentState.Permission[0].Permission | Should-ContainCollection 'AlterAnyEndpoint'

                    $currentState.Reasons | Should-BeCollection -Count 1
                    $currentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:Permission'
                    $currentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}], but was [{"State":"Grant","Permission":["ConnectSql","AlterAnyEndpoint"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                }
            }
        }
    }
}

Describe 'SqlPermission\GetCurrentState()' -Tag 'GetCurrentState' {
    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Get-SqlDscServerPermission'
                Property   = 'Permission'
            }
            @{
                Dependency = 'ConvertTo-SqlDscServerPermission'
                Property   = 'Permission'
            }
            @{
                Dependency = 'Test-DscProperty'
                Property   = 'PermissionToInclude'
            }
            @{
                Dependency = 'Test-DscProperty'
                Property   = 'PermissionToExclude'
            }
        )
    }

    Context 'When <Dependency> fails for <Property>' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -eq 'ConvertTo-SqlDscServerPermission')
            {
                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                }
            }
            elseif ($Dependency -eq 'Test-DscProperty')
            {
                Mock -CommandName Get-SqlDscServerPermission
                Mock -CommandName Test-DscProperty -MockWith {
                    return $false
                }
            }

            Mock -CommandName $Dependency -MockWith {
                throw 'Operation failed'
            } -ParameterFilter {
                $Dependency -ne 'Test-DscProperty' -or $Name -eq $Property
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlPermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.GetCurrentState(@{ Name = 'Sales' }) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }
        }
    }

    Context 'When there are no permission in the current state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance = [SqlPermission] @{
                    Name         = 'MockUserName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            Mock -CommandName Get-SqlDscServerPermission
        }

        It 'Should return empty collections for each state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                    @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                $currentState.Permission | Should-BeCollection -Count 3

                $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                $grantState | Should-BeTruthy
                $grantState.State | Should-Be 'Grant'
                $grantState.Permission | Should-BeFalsy

                $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantState | Should-BeTruthy
                $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                $grantWithGrantState.Permission | Should-BeFalsy

                $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                $denyState | Should-BeTruthy
                $denyState.State | Should-Be 'Deny'
                $denyState.Permission | Should-BeFalsy
            }
        }

        Context 'When using property Credential' {
            It 'Should return empty collections for each state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance.Credential = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )

                    $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                        @{
                            Name         = 'MockUserName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])

                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-BeFalsy

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-BeFalsy
                }
            }
        }
    }

    Context 'When there are permissions for only state Grant' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance = [SqlPermission] @{
                    Name         = 'MockUserName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $mockServerPermissionSet1.ConnectSql = $true

                $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                $mockServerPermissionInfo1.PermissionState = 'Grant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $mockServerPermissionSet2.AlterAnyEndpoint = $true

                $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                $mockServerPermissionInfo2.PermissionState = 'Grant'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                return $mockServerPermissionInfoCollection
            }
        }

        It 'Should return correct values for state Grant and empty collections for the two other states' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                    @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                $currentState.Permission | Should-BeCollection -Count 3

                $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                $grantState | Should-BeTruthy
                $grantState.State | Should-Be 'Grant'
                $grantState.Permission | Should-BeCollection -Count 2
                $grantState.Permission | Should-ContainCollection 'ConnectSql'
                $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantState | Should-BeTruthy
                $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                $grantWithGrantState.Permission | Should-BeFalsy

                $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                $denyState | Should-BeTruthy
                $denyState.State | Should-Be 'Deny'
                $denyState.Permission | Should-BeFalsy
            }
        }
    }

    Context 'When there are permissions for both state Grant and Deny' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance = [SqlPermission] @{
                    Name         = 'MockUserName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $mockServerPermissionSet1.ConnectSql = $true
                $mockServerPermissionSet1.AlterAnyEndpoint = $true

                $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                $mockServerPermissionInfo1.PermissionState = 'Grant'
                $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                $mockServerPermissionSet2.ViewServerState = $true

                $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                $mockServerPermissionInfo2.PermissionState = 'Deny'
                $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                return $mockServerPermissionInfoCollection
            }
        }

        It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                    @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                $currentState.Permission | Should-BeCollection -Count 3

                $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                $grantState | Should-BeTruthy
                $grantState.State | Should-Be 'Grant'
                $grantState.Permission | Should-ContainCollection 'ConnectSql'
                $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantState | Should-BeTruthy
                $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                $grantWithGrantState.Permission | Should-BeFalsy

                $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                $denyState | Should-BeTruthy
                $denyState.State | Should-Be 'Deny'
                $denyState.Permission | Should-ContainCollection 'ViewServerState'
            }
        }
    }

    Context 'When using parameter PermissionToInclude' {
        Context 'When the system is in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'AlterAnyEndpoint'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                    $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet1.ConnectSql = $true
                    $mockServerPermissionSet1.AlterAnyEndpoint = $true

                    $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo1.PermissionState = 'Grant'
                    $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                    $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet2.ViewServerState = $true

                    $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo2.PermissionState = 'Deny'
                    $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                    return $mockServerPermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                        @{
                            Name         = 'MockUserName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'ConnectSql'
                    $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'ViewServerState'

                    $currentState.PermissionToInclude | Should-BeCollection -Count 1
                    $currentState.PermissionToInclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToInclude[0].Permission | Should-Be 'AlterAnyEndpoint'
                }
            }
        }

        Context 'When the system is not in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'AlterAnyAvailabilityGroup'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                    $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet1.ConnectSql = $true
                    $mockServerPermissionSet1.AlterAnyEndpoint = $true

                    $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo1.PermissionState = 'Grant'
                    $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                    $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet2.ViewServerState = $true

                    $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo2.PermissionState = 'Deny'
                    $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                    return $mockServerPermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                        @{
                            Name         = 'MockUserName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'ConnectSql'
                    $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'ViewServerState'

                    $currentState.PermissionToInclude | Should-BeCollection -Count 1
                    $currentState.PermissionToInclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToInclude[0].Permission | Should-BeFalsy
                }
            }
        }
    }

    Context 'When using parameter PermissionToExclude' {
        Context 'When the system is in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'AlterAnyAvailabilityGroup'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                    $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet1.ConnectSql = $true
                    $mockServerPermissionSet1.AlterAnyEndpoint = $true

                    $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo1.PermissionState = 'Grant'
                    $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                    $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet2.ViewServerState = $true

                    $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo2.PermissionState = 'Deny'
                    $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                    return $mockServerPermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                        @{
                            Name         = 'MockUserName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'ConnectSql'
                    $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'ViewServerState'

                    $currentState.PermissionToExclude | Should-BeCollection -Count 1
                    $currentState.PermissionToExclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToExclude[0].Permission | Should-Be 'AlterAnyAvailabilityGroup'
                }
            }
        }

        Context 'When the system is not in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'AlterAnyEndpoint'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $mockServerPermissionInfoCollection = @()

                    $mockServerPermissionSet1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet1.ConnectSql = $true
                    $mockServerPermissionSet1.AlterAnyEndpoint = $true

                    $mockServerPermissionInfo1 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo1.PermissionState = 'Grant'
                    $mockServerPermissionInfo1.PermissionType = $mockServerPermissionSet1

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo1

                    $mockServerPermissionSet2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
                    $mockServerPermissionSet2.ViewServerState = $true

                    $mockServerPermissionInfo2 = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
                    $mockServerPermissionInfo2.PermissionState = 'Deny'
                    $mockServerPermissionInfo2.PermissionType = $mockServerPermissionSet2

                    $mockServerPermissionInfoCollection += $mockServerPermissionInfo2

                    return $mockServerPermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlPermissionInstance.GetCurrentState(
                        @{
                            Name         = 'MockUserName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'ServerPermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'ConnectSql'
                    $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'ViewServerState'

                    $currentState.PermissionToExclude | Should-BeCollection -Count 1
                    $currentState.PermissionToExclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToExclude[0].Permission | Should-BeFalsy
                }
            }
        }
    }
}

Describe 'SqlPermission\Set()' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockSqlPermissionInstance = [SqlPermission] @{
                Name         = 'MockUserName'
                InstanceName = 'NamedInstance'
                Permission   = [ServerPermission[]] @(
                    [ServerPermission] @{
                        State      = 'Grant'
                        Permission = @('ConnectSql')
                    }
                    [ServerPermission] @{
                        State      = 'GrantWithGrant'
                        Permission = @()
                    }
                    [ServerPermission] @{
                        State      = 'Deny'
                        Permission = @()
                    }
                )
            } |
                # Mock method Modify which is called by the base method Set().
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                    $script:mockMethodModifyCallCount += 1
                } -PassThru
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodModifyCallCount = 0
            $script:mockMethodTestCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $true
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 0
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $false
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 1
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }
}

Describe 'SqlPermission\Test()' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockSqlPermissionInstance = [SqlPermission] @{
                Name         = 'MockUserName'
                InstanceName = 'NamedInstance'
                Permission   = [ServerPermission[]] @(
                    [ServerPermission] @{
                        State      = 'Grant'
                        Permission = @('ConnectSql')
                    }
                    [ServerPermission] @{
                        State      = 'GrantWithGrant'
                        Permission = @()
                    }
                    [ServerPermission] @{
                        State      = 'Deny'
                        Permission = @()
                    }
                )
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodGetCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance.Test() | Should-BeTrue
                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }

                $script:mockSqlPermissionInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Permission'
                        ExpectedValue = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql', 'AlterAnyEndpoint')
                            }
                        )
                        ActualValue   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                        )
                    }
                )
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance.Test() | Should-BeFalse
                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }
}

Describe 'SqlPermission\Modify()' -Tag 'Modify' {
    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Test-SqlDscIsLogin'
            }
            @{
                Dependency = 'Test-SqlDscIsRole'
            }
            @{
                Dependency = 'Get-SqlDscLogin'
            }
            @{
                Dependency = 'Get-DscProperty'
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -ne 'Test-SqlDscIsLogin')
            {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $Dependency -ne 'Test-SqlDscIsRole'
                }
            }

            if ($Dependency -eq 'Get-DscProperty')
            {
                Mock -CommandName Get-SqlDscLogin
            }

            Mock -CommandName $Dependency -MockWith {
                throw 'Operation failed'
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlPermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{ Permission = @() }) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }
        }
    }

    Context 'When the principal does not exist' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                # This test does not set a desired state as it is not necessary for this test.
                $script:mockSqlPermissionInstance = [SqlPermission] @{
                    Name         = 'MockUserName'
                    InstanceName = 'NamedInstance'
                    # Credential is set to increase code coverage.
                    Credential   = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $false
            }

            Mock -CommandName Test-SqlDscIsRole -MockWith {
                return $false
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $mockSqlPermissionInstance.localizedData.NameIsMissing -f 'MockUserName', 'NamedInstance'

                $mockParameters = @{
                    Permission = [ServerPermission[]] @()
                }

                Set-StrictMode -Version 1.0
                $failure = { $mockSqlPermissionInstance.Modify($mockParameters) } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $failure.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }
        }
    }

    Context 'When the principal is a server role' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlPermissionInstance = [SqlPermission] @{
                    Name         = 'MockServerRole'
                    InstanceName = 'NamedInstance'
                    Permission   = [ServerPermission[]] @(
                        [ServerPermission] @{
                            State      = 'Grant'
                            Permission = @('ConnectSql')
                        }
                        [ServerPermission] @{
                            State      = 'GrantWithGrant'
                            Permission = @()
                        }
                        [ServerPermission] @{
                            State      = 'Deny'
                            Permission = @()
                        }
                    )
                }

                # This mocks the method GetCurrentState().
                $script:mockSqlPermissionInstance |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                        return [System.Collections.Hashtable] @{
                            Permission = [ServerPermission[]] @(
                                [ServerPermission] @{
                                    State      = 'Grant'
                                    Permission = @()
                                }
                                [ServerPermission] @{
                                    State      = 'GrantWithGrant'
                                    Permission = @()
                                }
                                [ServerPermission] @{
                                    State      = 'Deny'
                                    Permission = @()
                                }
                            )
                        }
                    }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            # Principal is not a login
            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $false
            }

            # Principal is a server role
            Mock -CommandName Test-SqlDscIsRole -MockWith {
                return $true
            }

            Mock -CommandName Get-SqlDscRole -MockWith {
                $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockServerObject.InstanceName = 'NamedInstance'

                return [Microsoft.SqlServer.Management.Smo.ServerRole]::new(
                    $mockServerObject,
                    'MockServerRole'
                )
            }

            Mock -CommandName Grant-SqlDscServerPermission
            Mock -CommandName Deny-SqlDscServerPermission
            Mock -CommandName Revoke-SqlDscServerPermission
        }

        It 'Should call the correct mock with the correct parameter values' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockParameters = @{
                    Permission = [ServerPermission[]] @(
                        [ServerPermission] @{
                            State      = 'Grant'
                            Permission = @('ConnectSql')
                        }
                        [ServerPermission] @{
                            State      = 'GrantWithGrant'
                            Permission = @()
                        }
                        [ServerPermission] @{
                            State      = 'Deny'
                            Permission = @()
                        }
                    )
                }

                $null = $mockSqlPermissionInstance.Modify($mockParameters)
            }

            Should-Invoke -CommandName Get-SqlDscRole -Exactly -Scope It -Times 1

            # Grants
            Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                $Permission -contains 'ConnectSql'
            } -Scope It -Times 1
        }
    }

    Context 'When property Permission is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Test-SqlDscIsRole -MockWith {
                    return $false
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        Permission = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = $mockSqlPermissionInstance.Modify($mockParameters)
                }

                # Grants
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1

                # GrantWithGrants
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyEndpoint' -and $WithGrant -eq $true
                } -Scope It -Times 1
            }
        }

        Context 'When a desired Deny permission is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @('ViewServerState')
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        Permission = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @('ViewServerState')
                            }
                        )
                    }

                    $null = $mockSqlPermissionInstance.Modify($mockParameters)
                }

                # Denies
                Should-Invoke -CommandName Deny-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ViewServerState'
                } -Scope It -Times 1
            }
        }

        Context 'When a desired permission is missing from the current state and there are four permissions that should not exist in the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('AlterAnyAvailabilityGroup', 'ViewServerState')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @('ControlServer')
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @('CreateEndpoint')
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        Permission = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = $mockSqlPermissionInstance.Modify($mockParameters)
                }

                # Revoking Grants
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyAvailabilityGroup' -and $Permission -contains 'ViewServerState' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1

                # Revoking GrantWithGrants
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ControlServer' -and $WithGrant -eq $true
                } -Scope It -Times 1

                # Revoking Denies
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'CreateEndpoint' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1

                # Adding new Grant
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1
            }
        }
    }

    Context 'When property PermissionToInclude is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        PermissionToInclude = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = $mockSqlPermissionInstance.Modify($mockParameters)
                }

                # Grants
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1

                # GrantWithGrants
                Should-Invoke -CommandName Grant-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyEndpoint' -and $WithGrant -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When property PermissionToExclude is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name                = 'MockUserName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('ConnectSql')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @('AlterAnyEndpoint')
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission
                Mock -CommandName Deny-SqlDscServerPermission
                Mock -CommandName Revoke-SqlDscServerPermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        PermissionToExclude = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('AlterAnyEndpoint')
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = $mockSqlPermissionInstance.Modify($mockParameters)
                }

                # Revoking Grants
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'ConnectSql' -and -not $PSBoundParameters.ContainsKey('WithGrant')
                } -Scope It -Times 1

                # Revoking GrantWithGrants
                Should-Invoke -CommandName Revoke-SqlDscServerPermission -Exactly -ParameterFilter {
                    $Permission -contains 'AlterAnyEndpoint' -and $WithGrant -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When Grant/Deny/Revoke commands fail to change permission' {
        Context 'When granting permissions' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
                Mock -CommandName Deny-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
                Mock -CommandName Revoke-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $script:mockSqlPermissionInstance.localizedData.FailedToSetPermission -f @(
                            'MockUserName'
                        )
                    )

                    $mockParameters = @{
                        Permission = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = { $script:mockSqlPermissionInstance.Modify($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }
            }
        }

        Context 'When revoking permissions' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlPermissionInstance = [SqlPermission] @{
                        Name         = 'MockUserName'
                        InstanceName = 'NamedInstance'
                        Permission   = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlPermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [ServerPermission[]] @(
                                    [ServerPermission] @{
                                        State      = 'Grant'
                                        Permission = @('AlterAnyEndpoint')
                                    }
                                    [ServerPermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [ServerPermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Server]::new()
                }

                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServerObject.InstanceName = 'NamedInstance'

                    return [Microsoft.SqlServer.Management.Smo.Login]::new(
                        $mockServerObject,
                        'MockUserName'
                    )
                }

                Mock -CommandName Grant-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
                Mock -CommandName Deny-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
                Mock -CommandName Revoke-SqlDscServerPermission -MockWith {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $script:mockSqlPermissionInstance.localizedData.FailedToRevokePermissionFromCurrentState -f @(
                            'MockUserName'
                        )
                    )

                    $mockParameters = @{
                        Permission = [ServerPermission[]] @(
                            [ServerPermission] @{
                                State      = 'Grant'
                                Permission = @('ConnectSql')
                            }
                            [ServerPermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [ServerPermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    $null = { $script:mockSqlPermissionInstance.Modify($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }
            }
        }
    }
}

Describe 'SqlPermission\AssertProperties()' -Tag 'AssertProperties' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockSqlPermissionInstance = [SqlPermission] @{}
        }
    }

    <#
        These tests just check for the string localized ID. Since the error is part
        of a command outside of SqlServerDsc, a small changes to the localized
        string should not fail these tests.
    #>
    Context 'When passing mutually exclusive parameters' {
        Context 'When passing Permission and PermissionToInclude' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        Permission          = [ServerPermission[]] @([ServerPermission] @{})
                        PermissionToInclude = [ServerPermission[]] @([ServerPermission] @{})
                    }

                    $null = { $mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage '*DRC0010*'
                }
            }
        }

        Context 'When passing Permission and PermissionToExclude' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockParameters = @{
                        Permission          = [ServerPermission[]] @([ServerPermission] @{})
                        PermissionToExclude = [ServerPermission[]] @([ServerPermission] @{})
                    }

                    $null = { $mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage '*DRC0010*'

                }
            }
        }
    }

    Context 'When not passing any permission property' {
        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $mockSqlPermissionInstance.localizedData.MustAssignOnePermissionProperty

                $null = { $mockSqlPermissionInstance.AssertProperties(@{}) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When a permission Property contain the same State twice' {
        BeforeDiscovery {
            $testCases = @(
                @{
                    MockPropertyName = 'Permission'
                }
                @{
                    MockPropertyName = 'PermissionToInclude'
                }
                @{
                    MockPropertyName = 'PermissionToExclude'
                }
            )
        }

        It 'Should throw the correct error for property <MockPropertyName>' -ForEach $testCases {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlPermissionInstance.localizedData.DuplicatePermissionState

                $mockParameters = @{
                    $MockPropertyName = [ServerPermission[]] @(
                        [ServerPermission] @{
                            State = 'Grant'
                        }
                        [ServerPermission] @{
                            State = 'Grant'
                        }
                    )
                }

                $null = { $script:mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When the property Permission is missing a state' {
        It 'Should throw the correct error' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlPermissionInstance.localizedData.MissingPermissionState

                $mockParameters = @{
                    Permission = [ServerPermission[]] @(
                        # Missing state Deny.
                        [ServerPermission] @{
                            State = 'Grant'
                        }
                        [ServerPermission] @{
                            State = 'GrantWithGrant'
                        }
                    )
                }

                $null = { $script:mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When a permission Property contain the same permission name twice' {
        BeforeDiscovery {
            $testCases = @(
                @{
                    MockPropertyName = 'Permission'
                }
                @{
                    MockPropertyName = 'PermissionToInclude'
                }
                @{
                    MockPropertyName = 'PermissionToExclude'
                }
            )
        }

        It 'Should throw the correct error for property <MockPropertyName>' -ForEach $testCases {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlPermissionInstance.localizedData.DuplicatePermissionBetweenState

                $mockParameters = @{
                    $MockPropertyName = [ServerPermission[]] @(
                        [ServerPermission] @{
                            State      = 'Grant'
                            Permission = 'ViewServerState'
                        }
                        [ServerPermission] @{
                            State      = 'Deny'
                            Permission = 'ViewServerState'
                        }
                    )
                }

                $null = { $script:mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When a permission Property does not specify any permission name' {
        BeforeDiscovery {
            $testCases = @(
                @{
                    MockPropertyName = 'PermissionToInclude'
                }
                @{
                    MockPropertyName = 'PermissionToExclude'
                }
            )
        }

        It 'Should throw the correct error for property <MockPropertyName>' -ForEach $testCases {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlPermissionInstance.localizedData.MustHaveMinimumOnePermissionInState -f @(
                    $MockPropertyName
                )

                $mockParameters = @{
                    $MockPropertyName = [ServerPermission[]] @(
                        [ServerPermission] @{
                            State      = 'Grant'
                            <#
                                    This should not be able to be $null since the property
                                    is mandatory but do allow empty collection. So no need
                                    to test using $null value.
                                #>
                            Permission = @()
                        }
                        [ServerPermission] @{
                            State      = 'Deny'
                            Permission = 'ViewServerState'
                        }
                    )
                }

                $null = { $script:mockSqlPermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }
}
