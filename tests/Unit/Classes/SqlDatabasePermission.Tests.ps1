<#
    .SYNOPSIS
        Unit test for SqlDatabasePermission DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $missingPrerequisiteCases = foreach ($property in @('Permission', 'PermissionToInclude', 'PermissionToExclude'))
    {
        @{
            PermissionProperty = $property
            Missing            = 'database'
        }
        @{
            PermissionProperty = $property
            Missing            = 'user or role'
        }
    }
}

BeforeAll {
    $initializePermissionResource = {
        param
        (
            [System.String]
            $PermissionProperty = 'PermissionToExclude',

            [System.String]
            $Missing
        )

        InModuleScope -Parameters @{
            PermissionProperty = $PermissionProperty
            Missing            = $Missing
        } -ScriptBlock {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Inventory')
            $mockDatabase | Add-Member -NotePropertyName Users -NotePropertyValue @{}
            $mockDatabase | Add-Member -NotePropertyName Roles -NotePropertyValue @{}
            $mockDatabase | Add-Member -NotePropertyName ApplicationRoles -NotePropertyValue @{}

            if ($Missing -ne 'database')
            {
                $mockServer.Databases.Add($mockDatabase)
            }

            $script:mockPermissionResource = [SqlDatabasePermission] @{
                InstanceName = 'NamedInstance'
                DatabaseName = 'Inventory'
                Name         = 'RemovedUser'
            }
            $script:mockPermissionResource.SqlServerObject = $mockServer
            $script:mockPermissionResource.$PermissionProperty = @(
                [DatabasePermission] @{
                    State      = 'Grant'
                    Permission = @('Update')
                }
            )

            if ($PermissionProperty -eq 'Permission')
            {
                foreach ($state in @('GrantWithGrant', 'Deny'))
                {
                    $script:mockPermissionResource.Permission += [DatabasePermission] @{
                        State      = $state
                        Permission = @()
                    }
                }
            }
        }
    }
}

Describe 'SqlDatabasePermission' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                $null = [SqlDatabasePermission]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                $instance = [SqlDatabasePermission]::new()
                $instance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                $instance = [SqlDatabasePermission]::new()
                $instance.GetType().Name | Should-Be 'SqlDatabasePermission'
            }
        }
    }
}

Describe 'SqlDatabasePermission\Get()' -Tag 'Get' {
    Context 'When the <Missing> is missing with <PermissionProperty>' -ForEach $missingPrerequisiteCases {
        BeforeAll {
            & $initializePermissionResource -PermissionProperty $PermissionProperty -Missing $Missing
            Mock -CommandName Get-SqlDscDatabasePermission
        }

        It 'Should return no permissions without querying them' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $currentState = $script:mockPermissionResource.Get()

                $currentState.Permission | Should-BeFalsy
                $currentState.PermissionToInclude | Should-BeFalsy
                $currentState.PermissionToExclude | Should-BeFalsy
            }

            Should-NotInvoke -CommandName Get-SqlDscDatabasePermission
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the desired permission exist' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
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
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.DatabaseName | Should-Be 'MockDatabaseName'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy
                    $currentState.Reasons | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-Be 'Connect'
                }
            }
        }

        Context 'When the desired permission exist and using parameter Credential' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Credential   = [System.Management.Automation.PSCredential]::new(
                            'MyCredentialUserName',
                            [SecureString]::new()
                        )
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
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
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Credential = $this.Credential
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.DatabaseName | Should-Be 'MockDatabaseName'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])

                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-Be 'Connect'

                    $currentState.Reasons | Should-BeFalsy
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the desired permission exist' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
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
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect', 'Update')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.DatabaseName | Should-Be 'MockDatabaseName'
                    $currentState.Name | Should-Be 'MockUserName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'

                    $currentState.Permission[0].State | Should-Be 'Grant'
                    $currentState.Permission[0].Permission | Should-ContainCollection 'Connect'
                    $currentState.Permission[0].Permission | Should-ContainCollection 'Update'

                    $currentState.Reasons | Should-BeCollection -Count 1
                    $currentState.Reasons[0].Code | Should-Be 'SqlDatabasePermission:SqlDatabasePermission:Permission'
                    $currentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["Connect"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}], but was [{"State":"Grant","Permission":["Connect","Update"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                }
            }
        }
    }
}

Describe 'SqlDatabasePermission\GetCurrentState()' -Tag 'GetCurrentState' {
    BeforeAll {
        Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
            return $true
        }
    }

    Context 'When the database name lookup fails during the permission read' {
        BeforeAll {
            Mock -CommandName ConvertTo-SqlDscDatabasePermission
        }

        It 'Should report the read failure before converting permissions' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabasePermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    DatabaseName = 'Inventory'
                }
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockServer.Databases.MockNamedLookupException = [System.InvalidOperationException]::new('Database name lookup failed')
                $mockResource.SqlServerObject = $mockServer
                $expectedMessage = $mockResource.localizedData.EvaluateDatabasePermissionForPrincipal -f @(
                    $mockResource.Name, $mockResource.DatabaseName, $mockResource.InstanceName
                )

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState(@{ Name = $mockResource.Name }) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Database name lookup failed*"
                $mockServer.Databases.NamedLookupCalls | Should-Be 1
            }

            Should-Invoke -CommandName Test-SqlDscIsDatabasePrincipal -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName ConvertTo-SqlDscDatabasePermission
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Test-SqlDscIsDatabasePrincipal'
                Property   = 'Permission'
            }
            @{
                Dependency = 'Get-SqlDscDatabasePermission'
                Property   = 'Permission'
            }
            @{
                Dependency = 'ConvertTo-SqlDscDatabasePermission'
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
            Mock -CommandName Get-SqlDscDatabasePermission
            Mock -CommandName ConvertTo-SqlDscDatabasePermission

            if ($Dependency -eq 'ConvertTo-SqlDscDatabasePermission')
            {
                Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo]::new()
                }
            }
            elseif ($Dependency -eq 'Test-DscProperty')
            {
                Mock -CommandName Test-DscProperty -MockWith {
                    return $false
                }
            }

            Mock -CommandName $Dependency -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Permission discovery failed' -Category ReadError
            } -ParameterFilter {
                $Dependency -ne 'Test-DscProperty' -or $Name -eq $Property
            }
        }

        It 'Should report the failure without returning permission state' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabasePermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    DatabaseName = 'Inventory'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $expectedMessage = $mockResource.localizedData.EvaluateDatabasePermissionForPrincipal -f @(
                    'Sales', 'Inventory', 'NamedInstance'
                )

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState(@{ Name = 'Sales' }) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Permission discovery failed*"
            }

            if ($Dependency -eq 'Test-SqlDscIsDatabasePrincipal')
            {
                Should-NotInvoke -CommandName Get-SqlDscDatabasePermission
            }

            if ($Dependency -in @('Test-SqlDscIsDatabasePrincipal', 'Get-SqlDscDatabasePermission'))
            {
                Should-NotInvoke -CommandName ConvertTo-SqlDscDatabasePermission
            }
        }
    }

    Context 'When there are no permission in the current state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                    Name         = 'MockUserName'
                    DatabaseName = 'MockDatabaseName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            }

            Mock -CommandName Get-SqlDscDatabasePermission
        }

        It 'Should return empty collections for each state' {
            InModuleScope -ScriptBlock {
                $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                    })

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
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
                    $script:mockSqlDatabasePermissionInstance.Credential = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )

                    $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                            Name         = 'MockUserName'
                            DatabaseName = 'MockDatabaseName'
                            InstanceName = 'NamedInstance'
                        })

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])

                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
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
                $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                    Name         = 'MockUserName'
                    DatabaseName = 'MockDatabaseName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            }

            Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Update = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Grant'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                return $mockDatabasePermissionInfoCollection
            }
        }

        It 'Should return correct values for state Grant and empty collections for the two other states' {
            InModuleScope -ScriptBlock {
                $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                    })

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                $currentState.Permission | Should-BeCollection -Count 3

                $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                $grantState | Should-BeTruthy
                $grantState.State | Should-Be 'Grant'
                $grantState.Permission | Should-BeCollection -Count 2
                $grantState.Permission | Should-ContainCollection 'Connect'
                $grantState.Permission | Should-ContainCollection 'Update'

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
                $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                    Name         = 'MockUserName'
                    DatabaseName = 'MockDatabaseName'
                    InstanceName = 'NamedInstance'
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            }

            Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet1.Connect = $true
                $mockDatabasePermissionSet1.Update = $true

                $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                $mockDatabasePermissionSet2.Select = $true

                $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                return $mockDatabasePermissionInfoCollection
            }
        }

        It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
            InModuleScope -ScriptBlock {
                $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                    })

                $currentState.Credential | Should-BeFalsy

                $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                $currentState.Permission | Should-BeCollection -Count 3

                $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                $grantState | Should-BeTruthy
                $grantState.State | Should-Be 'Grant'
                $grantState.Permission | Should-ContainCollection 'Connect'
                $grantState.Permission | Should-ContainCollection 'Update'

                $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                $grantWithGrantState | Should-BeTruthy
                $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                $grantWithGrantState.Permission | Should-BeFalsy

                $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                $denyState | Should-BeTruthy
                $denyState.State | Should-Be 'Deny'
                $denyState.Permission | Should-ContainCollection 'Select'
            }
        }
    }

    Context 'When using parameter PermissionToInclude' {
        Context 'When the system is in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = 'update'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                    $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet1.Connect = $true
                    $mockDatabasePermissionSet1.Update = $true

                    $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                    $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                    $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet2.Select = $true

                    $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                    $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                    return $mockDatabasePermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                            Name         = 'MockUserName'
                            DatabaseName = 'MockDatabaseName'
                            InstanceName = 'NamedInstance'
                        })

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'Connect'
                    $grantState.Permission | Should-ContainCollection 'Update'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'Select'

                    $currentState.PermissionToInclude | Should-BeCollection -Count 1
                    $currentState.PermissionToInclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToInclude[0].Permission | Should-Be 'Update'
                }
            }
        }

        Context 'When the system is not in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = 'alter'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                    $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet1.Connect = $true
                    $mockDatabasePermissionSet1.Update = $true

                    $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                    $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                    $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet2.Select = $true

                    $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                    $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                    return $mockDatabasePermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                            Name         = 'MockUserName'
                            DatabaseName = 'MockDatabaseName'
                            InstanceName = 'NamedInstance'
                        })

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'Connect'
                    $grantState.Permission | Should-ContainCollection 'Update'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'Select'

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
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = 'alter'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                    $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet1.Connect = $true
                    $mockDatabasePermissionSet1.Update = $true

                    $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                    $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                    $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet2.Select = $true

                    $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                    $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                    return $mockDatabasePermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                            Name         = 'MockUserName'
                            DatabaseName = 'MockDatabaseName'
                            InstanceName = 'NamedInstance'
                        })

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'Connect'
                    $grantState.Permission | Should-ContainCollection 'Update'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'Select'

                    $currentState.PermissionToExclude | Should-BeCollection -Count 1
                    $currentState.PermissionToExclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToExclude[0].Permission | Should-Be 'Alter'
                }
            }
        }

        Context 'When the system is not in the desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = 'update'
                        }
                    }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                    [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $mockDatabasePermissionInfoCollection = @()

                    $mockDatabasePermissionSet1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet1.Connect = $true
                    $mockDatabasePermissionSet1.Update = $true

                    $mockDatabasePermissionInfo1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo1.PermissionState = 'Grant'
                    $mockDatabasePermissionInfo1.PermissionType = $mockDatabasePermissionSet1

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo1

                    $mockDatabasePermissionSet2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionSet'
                    $mockDatabasePermissionSet2.Select = $true

                    $mockDatabasePermissionInfo2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo'
                    $mockDatabasePermissionInfo2.PermissionState = 'Deny'
                    $mockDatabasePermissionInfo2.PermissionType = $mockDatabasePermissionSet2

                    $mockDatabasePermissionInfoCollection += $mockDatabasePermissionInfo2

                    return $mockDatabasePermissionInfoCollection
                }
            }

            It 'Should return correct values for the states Grant and Deny and empty collections for the state GrantWithGrant' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabasePermissionInstance.GetCurrentState(@{
                            Name         = 'MockUserName'
                            DatabaseName = 'MockDatabaseName'
                            InstanceName = 'NamedInstance'
                        })

                    $currentState.Credential | Should-BeFalsy

                    $currentState.Permission.GetType().FullName | Should-Be 'DatabasePermission[]'
                    $currentState.Permission | Should-BeCollection -Count 3

                    $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })

                    $grantState | Should-BeTruthy
                    $grantState.State | Should-Be 'Grant'
                    $grantState.Permission | Should-ContainCollection 'Connect'
                    $grantState.Permission | Should-ContainCollection 'Update'

                    $grantWithGrantState = $currentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })

                    $grantWithGrantState | Should-BeTruthy
                    $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                    $grantWithGrantState.Permission | Should-BeFalsy

                    $denyState = $currentState.Permission.Where({ $_.State -eq 'Deny' })

                    $denyState | Should-BeTruthy
                    $denyState.State | Should-Be 'Deny'
                    $denyState.Permission | Should-ContainCollection 'Select'

                    $currentState.PermissionToExclude | Should-BeCollection -Count 1
                    $currentState.PermissionToExclude[0].State | Should-Be 'Grant'
                    $currentState.PermissionToExclude[0].Permission | Should-BeFalsy
                }
            }
        }
    }
}

Describe 'SqlDatabasePermission\Set()' -Tag 'Set' {
    Context 'When the current permissions cannot be read' {
        BeforeAll {
            & $initializePermissionResource

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $true
            }

            Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Permission read failed' -Category ReadError
            }

            Mock -CommandName Set-SqlDscDatabasePermission
        }

        It 'Should report the failure before changing permissions' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockPermissionResource.Set() } |
                    Should-Throw -ExceptionMessage '*Permission read failed*'
            }

            Should-NotInvoke -CommandName Set-SqlDscDatabasePermission
        }
    }

    Context 'When the <Missing> is still missing at Set() with <PermissionProperty>' -ForEach $missingPrerequisiteCases {
        BeforeAll {
            & $initializePermissionResource -PermissionProperty $PermissionProperty -Missing $Missing
            Mock -CommandName Set-SqlDscDatabasePermission
        }

        It 'Should report the missing prerequisite before changing permissions' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $failure = { $script:mockPermissionResource.Set() } | Should-Throw

                $failure.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }

            Should-NotInvoke -CommandName Set-SqlDscDatabasePermission
        }
    }

    BeforeDiscovery {
        $createdUserCases = @(
            @{ HasUpdate = $true }
            @{ HasUpdate = $false }
        )
    }

    Context 'When another resource creates the user before Set() with Update set to <HasUpdate>' -ForEach $createdUserCases {
        BeforeAll {
            & $initializePermissionResource

            Mock -CommandName Get-SqlDscDatabasePermission -MockWith {
                if ($HasUpdate)
                {
                    $mockPermission = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()
                    $mockPermission.Update = $true

                    return [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo] @{
                        PermissionState = 'Grant'
                        PermissionType  = $mockPermission
                    }
                }
            }

            Mock -CommandName Set-SqlDscDatabasePermission
        }

        It 'Should check the new user and revoke Update only if granted' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = $script:mockPermissionResource.Test()

                $mockDatabase = $script:mockPermissionResource.SqlServerObject.Databases['Inventory']
                $mockDatabase.Users['RemovedUser'] = [PSCustomObject] @{ Name = 'RemovedUser' }

                $script:mockPermissionResource.Set()
            }

            Should-Invoke -CommandName Get-SqlDscDatabasePermission -Exactly -Times 1 -Scope It

            if ($HasUpdate)
            {
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Name -eq 'RemovedUser' -and $State -eq 'Revoke' -and $Permission.Update
                }
            }
            else
            {
                Should-NotInvoke -CommandName Set-SqlDscDatabasePermission
            }
        }
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                Name         = 'MockUserName'
                DatabaseName = 'MockDatabaseName'
                InstanceName = 'NamedInstance'
                Permission   = [DatabasePermission[]] @(
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect')
                    }
                    [DatabasePermission] @{
                        State      = 'GrantWithGrant'
                        Permission = @()
                    }
                    [DatabasePermission] @{
                        State      = 'Deny'
                        Permission = @()
                    }
                )
            } |
                # Mock method GetCurrentState() which is called by the base method Get()
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                    return [System.Collections.Hashtable] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        ServerName   = Get-ComputerName
                    }
                } -PassThru |
                # Mock method Modify which is called by the base method Set().
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                    $script:mockMethodModifyCallCount += 1
                } -PassThru
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockMethodModifyCallCount = 0
            $script:mockMethodTestCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $true
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 0
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $false
                    }

                $script:mockSqlDatabasePermissionInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Permission'
                        ExpectedValue = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect', 'Update')
                            }
                        )
                        ActualValue   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                        )
                    }
                )
            }
        }

        It 'Should call method Modify()' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 1
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }
}

Describe 'SqlDatabasePermission\Test()' -Tag 'Test' {
    Context 'When the <Missing> is missing with <PermissionProperty>' -ForEach $missingPrerequisiteCases {
        BeforeAll {
            & $initializePermissionResource -PermissionProperty $PermissionProperty -Missing $Missing
        }

        It 'Should return false so DSC can apply the configuration' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockPermissionResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When a database role is created between permission checks' {
        BeforeAll {
            & $initializePermissionResource
            Mock -CommandName Get-SqlDscDatabasePermission
        }

        It 'Should satisfy an exclusion only after the role exists without the permission' {
            InModuleScope -ScriptBlock {
                $script:mockPermissionResource.Name = 'ReportReaders'
                $mockDatabase = $script:mockPermissionResource.SqlServerObject.Databases['Inventory']

                Set-StrictMode -Version 1.0
                $script:mockPermissionResource.Test() | Should-BeFalse

                $mockDatabase.Roles['ReportReaders'] = [PSCustomObject] @{
                    Name        = 'ReportReaders'
                    IsFixedRole = $false
                }

                $script:mockPermissionResource.Test() | Should-BeTrue
            }

            Should-Invoke -CommandName Get-SqlDscDatabasePermission -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the database disappears after the principal check' {
        BeforeAll {
            & $initializePermissionResource -Missing 'database'
            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $true
            }
        }

        It 'Should return false for the missing database' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockPermissionResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When permissions cannot be read for an existing user' {
        BeforeAll {
            & $initializePermissionResource

            InModuleScope -ScriptBlock {
                $script:mockPermissionResource.Name = 'ExistingUser'
                $mockDatabase = $script:mockPermissionResource.SqlServerObject.Databases['Inventory']
                $mockDatabase.Users['ExistingUser'] = [PSCustomObject] @{ Name = 'ExistingUser' }
                $mockDatabase | Add-Member -MemberType ScriptMethod -Name EnumDatabasePermissions -Force -Value {
                    throw 'Permission read failed'
                }
            }
        }

        It 'Should report the read failure' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $failure = { $script:mockPermissionResource.Test() } | Should-Throw -ExceptionMessage '*Permission read failed*'

                $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
            }
        }
    }

    Context 'When the principal lookup fails' {
        BeforeAll {
            & $initializePermissionResource

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                throw 'Principal lookup failed'
            }

            Mock -CommandName Get-SqlDscDatabasePermission
        }

        It 'Should report the lookup failure' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $failure = { $script:mockPermissionResource.Test() } | Should-Throw -ExceptionMessage '*Principal lookup failed*'

                $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
            }

            Should-NotInvoke -CommandName Get-SqlDscDatabasePermission
        }
    }

    BeforeDiscovery {
        $fixedRoleCases = @(
            @{
                PermissionProperty = 'PermissionToExclude'
                Permissions        = @('Update')
            }
            @{
                PermissionProperty = 'PermissionToInclude'
                Permissions        = @('Update')
            }
            @{
                PermissionProperty = 'Permission'
                Permissions        = @('Update')
            }
            @{
                PermissionProperty = 'Permission'
                Permissions        = @()
            }
        )
    }

    Context 'When <PermissionProperty> specifies <Permissions.Count> permissions for a fixed database role' -ForEach $fixedRoleCases {
        BeforeAll {
            & $initializePermissionResource -PermissionProperty $PermissionProperty
        }

        It 'Should reject the unsupported principal' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $script:mockPermissionResource.Name = 'db_datareader'
                $script:mockPermissionResource.SqlServerObject.Databases['Inventory'].Roles['db_datareader'] = [PSCustomObject] @{
                    Name        = 'db_datareader'
                    IsFixedRole = $true
                }

                $script:mockPermissionResource.$PermissionProperty[0].Permission = $Permissions

                Set-StrictMode -Version 1.0
                $failure = { $script:mockPermissionResource.Test() } | Should-Throw

                $failure.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }
        }
    }

    Context 'When a missing user also needs a permission' {
        BeforeAll {
            & $initializePermissionResource
            Mock -CommandName Get-SqlDscDatabasePermission
        }

        It 'Should return false without reading permissions' {
            InModuleScope -ScriptBlock {
                $script:mockPermissionResource.PermissionToInclude = @(
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect')
                    }
                )

                Set-StrictMode -Version 1.0
                $script:mockPermissionResource.Test() | Should-BeFalse
            }

            Should-NotInvoke -CommandName Get-SqlDscDatabasePermission
        }
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                Name         = 'MockUserName'
                DatabaseName = 'MockDatabaseName'
                InstanceName = 'NamedInstance'
                Permission   = [DatabasePermission[]] @(
                    [DatabasePermission] @{
                        State      = 'Grant'
                        Permission = @('Connect')
                    }
                    [DatabasePermission] @{
                        State      = 'GrantWithGrant'
                        Permission = @()
                    }
                    [DatabasePermission] @{
                        State      = 'Deny'
                        Permission = @()
                    }
                )
            } |
                # Mock method GetCurrentState() which is called by the base method Get()
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                    return [System.Collections.Hashtable] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        ServerName   = Get-ComputerName
                    }
                } -PassThru
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockMethodGetCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance.Test() | Should-BeTrue

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }

                $script:mockSqlDatabasePermissionInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Permission'
                        ExpectedValue = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect', 'Update')
                            }
                        )
                        ActualValue   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                        )
                    }
                )
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabasePermissionInstance.Test() | Should-BeFalse

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }
}

Describe 'SqlDatabasePermission\Modify()' -Tag 'Modify' {
    Context 'When the database collection read fails' {
        BeforeAll {
            Mock -CommandName ConvertFrom-SqlDscDatabasePermission
            Mock -CommandName Set-SqlDscDatabasePermission
        }

        It 'Should report the read failure before changing permissions' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabasePermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    DatabaseName = 'Inventory'
                }
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockDatabaseCollection = $mockServer.Databases
                $mockServer.MockDatabasesException = [System.InvalidOperationException]::new('Database collection read failed')
                $mockResource.SqlServerObject = $mockServer
                $expectedMessage = $mockResource.localizedData.EvaluateDatabasePermissionForPrincipal -f @(
                    $mockResource.Name, $mockResource.DatabaseName, $mockResource.InstanceName
                )
                $properties = @{
                    PermissionToInclude = @([DatabasePermission] @{ State = 'Grant'; Permission = @('Update') })
                }

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.Modify($properties) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Database collection read failed*"
                $mockDatabaseCollection.NamedLookupCalls | Should-Be 0
            }

            Should-NotInvoke -CommandName ConvertFrom-SqlDscDatabasePermission
            Should-NotInvoke -CommandName Set-SqlDscDatabasePermission
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Test-SqlDscIsDatabasePrincipal'
            }
            @{
                Dependency = 'Get-DscProperty'
            }
        )
        $changeFailureCases = @(
            @{
                Operation  = 'grant'
                Property   = 'PermissionToInclude'
                Dependency = 'ConvertFrom-SqlDscDatabasePermission'
                MessageKey = 'FailedToSetPermission'
            }
            @{
                Operation  = 'revoke'
                Property   = 'PermissionToExclude'
                Dependency = 'ConvertFrom-SqlDscDatabasePermission'
                MessageKey = 'FailedToSetPermission'
            }
            @{
                Operation  = 'grant'
                Property   = 'PermissionToInclude'
                Dependency = 'Set-SqlDscDatabasePermission'
                MessageKey = 'FailedToSetPermission'
            }
            @{
                Operation  = 'revoke'
                Property   = 'PermissionToExclude'
                Dependency = 'Set-SqlDscDatabasePermission'
                MessageKey = 'FailedToRevokePermissionFromCurrentState'
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -eq 'Get-DscProperty')
            {
                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }
            }

            Mock -CommandName $Dependency -MockWith {
                throw 'Operation failed'
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlDatabasePermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    DatabaseName = 'Inventory'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{ Permission = @() }) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }
        }
    }

    Context 'When <Dependency> reports a non-terminating error during a <Operation>' -ForEach $changeFailureCases {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $true
            }

            Mock -CommandName Set-SqlDscDatabasePermission
            Mock -CommandName $Dependency -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Permission change failed' -Category InvalidOperation
            }
        }

        It 'Should stop before applying any further permission changes' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlDatabasePermission] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    DatabaseName = 'Inventory'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $changes = @{
                    $Property = [DatabasePermission[]] @(
                        [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = @('Connect')
                        }
                        [DatabasePermission] @{
                            State      = 'Deny'
                            Permission = @('Update')
                        }
                    )
                }
                $expectedMessage = $mockResource.localizedData[$MessageKey] -f 'Sales', 'Inventory'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.Modify($changes) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Permission change failed*"
            }

            Should-Invoke -CommandName $Dependency -Exactly -Times 1 -Scope It

            if ($Dependency -eq 'ConvertFrom-SqlDscDatabasePermission')
            {
                Should-NotInvoke -CommandName Set-SqlDscDatabasePermission
            }
        }
    }

    Context 'When the database principal does not exist' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                # This test does not set a desired state as it is not necessary for this test.
                $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                    Name         = 'MockUserName'
                    DatabaseName = 'MockDatabaseName'
                    InstanceName = 'NamedInstance'
                    # Credential is set to increase code coverage.
                    Credential   = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )
                }
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            }

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $false
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $mockSqlDatabasePermissionInstance.localizedData.NameIsMissing -f 'MockUserName', 'MockDatabaseName', 'NamedInstance'

                $mockParameters = @{
                    Permission = [DatabasePermission[]] @()
                }

                Set-StrictMode -Version 1.0
                $failure = { $mockSqlDatabasePermissionInstance.Modify($mockParameters) } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $failure.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            }
        }
    }

    Context 'When property Permission is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('Update')
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    $null = $mockSqlDatabasePermissionInstance.Modify(@{
                            Permission = [DatabasePermission[]] @(
                                [DatabasePermission] @{
                                    State      = 'Grant'
                                    Permission = @('Connect')
                                }
                                [DatabasePermission] @{
                                    State      = 'GrantWithGrant'
                                    Permission = @('Update')
                                }
                                [DatabasePermission] @{
                                    State      = 'Deny'
                                    Permission = @()
                                }
                            )
                        })
                }

                # Grants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Grant' -and $Permission.Connect -eq $true
                } -Scope It -Times 1

                # GrantWithGrants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Grant' -and $Permission.Update -eq $true
                } -Scope It -Times 1
            }
        }

        Context 'When a desired permission is missing from the current state and there are four permissions that should not exist in the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Alter', 'Select')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @('Delete')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @('CreateDatabase')
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    $null = $mockSqlDatabasePermissionInstance.Modify(@{
                            Permission = [DatabasePermission[]] @(
                                [DatabasePermission] @{
                                    State      = 'Grant'
                                    Permission = @('Connect')
                                }
                                [DatabasePermission] @{
                                    State      = 'GrantWithGrant'
                                    Permission = @()
                                }
                                [DatabasePermission] @{
                                    State      = 'Deny'
                                    Permission = @()
                                }
                            )
                        })
                }

                # Revoking Grants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Revoke' -and $Permission.Alter -eq $true -and $Permission.Select -eq $true
                } -Scope It -Times 1

                # Revoking GrantWithGrants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Revoke' -and $Permission.Delete -eq $true
                } -Scope It -Times 1

                # Revoking Denies
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Revoke' -and $Permission.CreateDatabase -eq $true
                } -Scope It -Times 1

                # Adding new Grant
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Grant' -and $Permission.Connect -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When property PermissionToInclude is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToInclude = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('Update')
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    $null = $mockSqlDatabasePermissionInstance.Modify(@{
                            PermissionToInclude = [DatabasePermission[]] @(
                                [DatabasePermission] @{
                                    State      = 'Grant'
                                    Permission = @('Connect')
                                }
                                [DatabasePermission] @{
                                    State      = 'GrantWithGrant'
                                    Permission = @('Update')
                                }
                                [DatabasePermission] @{
                                    State      = 'Deny'
                                    Permission = @()
                                }
                            )
                        })
                }

                # Grants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Grant' -and $Permission.Connect -eq $true
                } -Scope It -Times 1

                # GrantWithGrants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Grant' -and $Permission.Update -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When property PermissionToExclude is not in desired state' {
        Context 'When a desired permissions is missing from the current state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name                = 'MockUserName'
                        DatabaseName        = 'MockDatabaseName'
                        InstanceName        = 'NamedInstance'
                        PermissionToExclude = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @('Update')
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @('Update')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission
            }

            It 'Should call the correct mock with the correct parameter values' {
                InModuleScope -ScriptBlock {
                    $null = $mockSqlDatabasePermissionInstance.Modify(@{
                            PermissionToExclude = [DatabasePermission[]] @(
                                [DatabasePermission] @{
                                    State      = 'Grant'
                                    Permission = @('Connect')
                                }
                                [DatabasePermission] @{
                                    State      = 'GrantWithGrant'
                                    Permission = @('Update')
                                }
                                [DatabasePermission] @{
                                    State      = 'Deny'
                                    Permission = @()
                                }
                            )
                        })
                }

                # Revoking Grants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Revoke' -and $Permission.Connect -eq $true
                } -Scope It -Times 1

                # Revoking GrantWithGrants
                Should-Invoke -CommandName Set-SqlDscDatabasePermission -Exactly -ParameterFilter {
                    $State -eq 'Revoke' -and $Permission.Update -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When Set-SqlDscDatabasePermission fails to change permission' {
        Context 'When granting permissions' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission -MockWith {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $mockSqlDatabasePermissionInstance.localizedData.FailedToSetPermission
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $mockErrorMessage -f @(
                        'MockUserName'
                        'MockDatabaseName'
                    )
                )

                InModuleScope -ScriptBlock {
                    $null = {
                        $null = $mockSqlDatabasePermissionInstance.Modify(@{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            })
                    } | Should-Throw -ExceptionMessage $mockErrorRecord
                }
            }
        }

        Context 'When revoking permissions' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{
                        Name         = 'MockUserName'
                        DatabaseName = 'MockDatabaseName'
                        InstanceName = 'NamedInstance'
                        Permission   = [DatabasePermission[]] @(
                            [DatabasePermission] @{
                                State      = 'Grant'
                                Permission = @('Connect')
                            }
                            [DatabasePermission] @{
                                State      = 'GrantWithGrant'
                                Permission = @()
                            }
                            [DatabasePermission] @{
                                State      = 'Deny'
                                Permission = @()
                            }
                        )
                    }

                    # This mocks the method GetCurrentState().
                    $script:mockSqlDatabasePermissionInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Update')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            }
                        }
                }

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                }

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                Mock -CommandName Set-SqlDscDatabasePermission -MockWith {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $mockSqlDatabasePermissionInstance.localizedData.FailedToRevokePermissionFromCurrentState
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $mockErrorMessage -f @(
                        'MockUserName'
                        'MockDatabaseName'
                    )
                )

                InModuleScope -ScriptBlock {
                    $null = {
                        $null = $mockSqlDatabasePermissionInstance.Modify(@{
                                Permission = [DatabasePermission[]] @(
                                    [DatabasePermission] @{
                                        State      = 'Grant'
                                        Permission = @('Connect')
                                    }
                                    [DatabasePermission] @{
                                        State      = 'GrantWithGrant'
                                        Permission = @()
                                    }
                                    [DatabasePermission] @{
                                        State      = 'Deny'
                                        Permission = @()
                                    }
                                )
                            })
                    } | Should-Throw -ExceptionMessage $mockErrorRecord
                }
            }
        }
    }
}

Describe 'SqlDatabasePermission\AssertProperties()' -Tag 'AssertProperties' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlDatabasePermissionInstance = [SqlDatabasePermission] @{}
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

                    $mockParameters = @{
                        Permission          = [DatabasePermission[]] @([DatabasePermission] @{})
                        PermissionToInclude = [DatabasePermission[]] @([DatabasePermission] @{})
                    }

                    $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage '*DRC0010*'
                }
            }
        }

        Context 'When passing Permission and PermissionToExclude' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {

                    $mockParameters = @{
                        Permission          = [DatabasePermission[]] @([DatabasePermission] @{})
                        PermissionToExclude = [DatabasePermission[]] @([DatabasePermission] @{})
                    }

                    $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage '*DRC0010*'
                }
            }
        }
    }

    Context 'When not passing any permission property' {
        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlDatabasePermissionInstance.localizedData.MustAssignOnePermissionProperty

                $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties(@{}) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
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

                $mockErrorMessage = $script:mockSqlDatabasePermissionInstance.localizedData.DuplicatePermissionState

                $mockParameters = @{
                    $MockPropertyName = [DatabasePermission[]] @(
                        [DatabasePermission] @{
                            State = 'Grant'
                        }
                        [DatabasePermission] @{
                            State = 'Grant'
                        }
                    )
                }

                $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When the property Permission is missing a state' {
        It 'Should throw the correct error' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlDatabasePermissionInstance.localizedData.MissingPermissionState

                $mockParameters = @{
                    Permission = [DatabasePermission[]] @(
                        # Missing state Deny.
                        [DatabasePermission] @{
                            State = 'Grant'
                        }
                        [DatabasePermission] @{
                            State = 'GrantWithGrant'
                        }
                    )
                }

                $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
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

                $mockErrorMessage = $script:mockSqlDatabasePermissionInstance.localizedData.DuplicatePermissionBetweenState

                $mockParameters = @{
                    $MockPropertyName = [DatabasePermission[]] @(
                        [DatabasePermission] @{
                            State      = 'Grant'
                            Permission = 'Select'
                        }
                        [DatabasePermission] @{
                            State      = 'Deny'
                            Permission = 'Select'
                        }
                    )
                }

                $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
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

                $mockErrorMessage = $script:mockSqlDatabasePermissionInstance.localizedData.MustHaveMinimumOnePermissionInState -f $MockPropertyName

                $mockParameters = @{
                    $MockPropertyName = [DatabasePermission[]] @(
                        [DatabasePermission] @{
                            State      = 'Grant'
                            <#
                                    This should not be able to be $null since the property
                                    is mandatory but do allow empty collection. So no need
                                    to test using $null value.
                                #>
                            Permission = @()
                        }
                        [DatabasePermission] @{
                            State      = 'Deny'
                            Permission = 'Select'
                        }
                    )
                }

                $null = { $script:mockSqlDatabasePermissionInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }
}
