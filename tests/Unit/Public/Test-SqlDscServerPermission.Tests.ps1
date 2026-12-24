[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscServerPermission' -Tag 'Public' {
    Context 'When testing parameter sets' {
        It 'Should have exactly four parameter sets' {
            (Get-Command -Name 'Test-SqlDscServerPermission').ParameterSets.Count | Should-Be 4
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscServerPermission'
                MockParameterSetName   = 'LoginGrant'
                MockExpectedParameters = '-Login <Login> -Grant -Permission <SqlServerPermission[]> [-WithGrant] [-ExactMatch] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Test-SqlDscServerPermission'
                MockParameterSetName   = 'LoginDeny'
                MockExpectedParameters = '-Login <Login> -Deny -Permission <SqlServerPermission[]> [-WithGrant] [-ExactMatch] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Test-SqlDscServerPermission'
                MockParameterSetName   = 'ServerRoleGrant'
                MockExpectedParameters = '-ServerRole <ServerRole> -Grant -Permission <SqlServerPermission[]> [-WithGrant] [-ExactMatch] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Test-SqlDscServerPermission'
                MockParameterSetName   = 'ServerRoleDeny'
                MockExpectedParameters = '-ServerRole <ServerRole> -Deny -Permission <SqlServerPermission[]> [-WithGrant] [-ExactMatch] [<CommonParameters>]'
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
                MockCommandName                = 'Test-SqlDscServerPermission'
                MockParameterSetName           = 'LoginGrant'
                MockExpectedPipelineParameters = @('Login')
            }
            @{
                MockCommandName                = 'Test-SqlDscServerPermission'
                MockParameterSetName           = 'LoginDeny'
                MockExpectedPipelineParameters = @('Login')
            }
            @{
                MockCommandName                = 'Test-SqlDscServerPermission'
                MockParameterSetName           = 'ServerRoleGrant'
                MockExpectedPipelineParameters = @('ServerRole')
            }
            @{
                MockCommandName                = 'Test-SqlDscServerPermission'
                MockParameterSetName           = 'ServerRoleDeny'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscServerPermission').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }

    Context 'When testing parameter properties' {
        It 'Should have Permission parameter allow empty collections' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscServerPermission').Parameters['Permission']
            $allowEmptyCollectionAttribute = $parameterInfo.Attributes | Where-Object { $_.GetType().Name -eq 'AllowEmptyCollectionAttribute' }
            $allowEmptyCollectionAttribute | Should-BeTruthy
        }
    }

    Context 'When testing permissions successfully' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                # Mock ServerPermissionInfo with ConnectSql permission in Grant state
                $mockPermissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                $mockPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockPermissionSet.ConnectSql = $true

                $mockInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockInfo.PermissionState = $mockState  # Will be set by parameter filter
                $mockInfo.PermissionType = $mockPermissionSet

                $mockPermissionInfo += $mockInfo

                return $mockPermissionInfo
            } -ParameterFilter { $mockState = 'Grant'; $true }

            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                return @(
                    [PSCustomObject] @{
                        State = 'Grant'
                        Permission = @('ConnectSql')
                    }
                    [PSCustomObject] @{
                        State = 'GrantWithGrant'
                        Permission = @('ConnectSql')
                    }
                    [PSCustomObject] @{
                        State = 'Deny'
                        Permission = @('ConnectSql')
                    }
                )
            }
        }

        It 'Should return true when testing grant permissions for login' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -Login $mockLogin -Grant -Permission ConnectSql

                $result | Should-BeTrue
            }
        }

        It 'Should return true when testing deny permissions for login' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -Login $mockLogin -Deny -Permission ConnectSql

                $result | Should-BeTrue
            }
        }

        It 'Should return true when testing grant permissions for server role' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -ServerRole $mockServerRole -Grant -Permission ConnectSql

                $result | Should-BeTrue
            }
        }

        It 'Should return true when testing deny permissions for server role' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -ServerRole $mockServerRole -Deny -Permission ConnectSql

                $result | Should-BeTrue
            }
        }

        It 'Should handle WithGrant parameter correctly' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -Login $mockLogin -Grant -Permission ConnectSql -WithGrant

                $result | Should-BeTrue
            }
        }

        It 'Should call Get-SqlDscServerPermission with correct parameters' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $null = Test-SqlDscServerPermission -Login $mockLogin -Grant -Permission ConnectSql

                Should-Invoke -CommandName Get-SqlDscServerPermission -ParameterFilter {
                    $ServerObject -ne $null -and
                    $Name -eq 'TestUser' -and
                    $ErrorAction -eq 'Stop'
                } -Times 1
            }
        }
    }

    Context 'When permissions are not in desired state' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                # Mock ServerPermissionInfo with ViewServerState permission in Grant state (not the desired ConnectSql)
                $mockPermissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                $mockPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockPermissionSet.ViewServerState = $true

                $mockInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockInfo.PermissionState = 'Grant'
                $mockInfo.PermissionType = $mockPermissionSet

                $mockPermissionInfo += $mockInfo

                return $mockPermissionInfo
            }

            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                return @(
                    [PSCustomObject] @{
                        State = 'Grant'
                        Permission = @('ViewServerState')  # Different permission than what's being tested
                    }
                )
            }
        }

        It 'Should return false when permissions are not in desired state' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $result = Test-SqlDscServerPermission -Login $mockLogin -Grant -Permission ConnectSql

                $result | Should-BeFalse
            }
        }
    }

    BeforeDiscovery {
        $mockPermissionFailures = @(
            @{ FailureStage = 'Lookup'; ExpectedConversionCalls = 0 }
            @{ FailureStage = 'Enumeration'; ExpectedConversionCalls = 0 }
            @{ FailureStage = 'Conversion'; ExpectedConversionCalls = 1 }
        )
    }

    Context 'When a server permission check fails during <FailureStage>' -ForEach $mockPermissionFailures {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFailedLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerObject, $FailureStage)
            $mockNextLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerObject, 'NextLogin')
            $mockLogins = @($mockFailedLogin, $mockNextLogin)

            $mockFailure = [Microsoft.SqlServer.Management.Smo.FailedOperationException]::new("$FailureStage failed")
            $mockServerObject.MockEnumServerPermissionsExceptions['Enumeration'] = $mockFailure
            $mockServerObject.MockEnumServerPermissionsResults['Conversion'] = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @(
                [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo]::new()
            )

            Mock -CommandName Test-SqlDscIsLogin -ParameterFilter { $Name -eq 'Lookup' } -MockWith {
                throw $mockFailure
            }

            Mock -CommandName Test-SqlDscIsLogin -MockWith { return $true }

            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                throw $mockFailure
            }

            Mock -CommandName ConvertTo-Json
        }

        It 'Should record the original error and compare the next login with ErrorAction SilentlyContinue' {
            $parameters = @{
                Grant         = $true
                Permission    = @()
                ErrorAction   = 'SilentlyContinue'
                ErrorVariable = 'permissionErrors'
            }

            $result = @($mockLogins | Test-SqlDscServerPermission @parameters)

            $permissionError = $permissionErrors[-1]
            ($permissionError.FullyQualifiedErrorId -split ',')[-1] | Should-Be 'Test-SqlDscServerPermission'
            [object]::ReferenceEquals($permissionError.Exception.GetBaseException(), $mockFailure) | Should-BeTrue
            $result.Count | Should-Be 2
            $result[0] | Should-BeFalse
            $result[1] | Should-BeTrue
            Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'NextLogin'
            }

            if ($ExpectedConversionCalls)
            {
                Should-Invoke -CommandName ConvertTo-SqlDscServerPermission -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName ConvertTo-SqlDscServerPermission
            }

            Should-NotInvoke -CommandName ConvertTo-Json
        }

        It 'Should let a typed catch handle the original error before producing output or comparing the next login' {
            $permissionError = $null
            $permissionOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                $mockLogins | Test-SqlDscServerPermission -Grant -Permission @() -ErrorAction 'Stop' |
                    ForEach-Object -Process { $permissionOutput.Add($_) }
            }
            catch [Microsoft.SqlServer.Management.Smo.FailedOperationException]
            {
                $permissionError = $_
            }

            [object]::ReferenceEquals($permissionError.Exception.GetBaseException(), $mockFailure) | Should-BeTrue
            $permissionOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Test-SqlDscIsLogin -ParameterFilter { $Name -eq 'NextLogin' }

            if ($ExpectedConversionCalls)
            {
                Should-Invoke -CommandName ConvertTo-SqlDscServerPermission -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName ConvertTo-SqlDscServerPermission
            }

            Should-NotInvoke -CommandName ConvertTo-Json
        }
    }

    Context 'When testing with empty permission collection' {
        BeforeDiscovery {
            $mockPrincipalTypes = @(
                @{ PrincipalParameter = 'Login' }
                @{ PrincipalParameter = 'ServerRole' }
            )
        }

        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerObject, 'TestUser')
            $mockServerRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockServerObject, 'TestRole')

            $mockServerObject.Logins[$mockLogin.Name] = $mockLogin
            $mockServerObject.Roles[$mockServerRole.Name] = $mockServerRole
            $mockPrincipals = @{
                Login      = $mockLogin
                ServerRole = $mockServerRole
            }
        }

        Context 'When no permissions exist' {
            It 'Should match an empty desired set for <PrincipalParameter>' -ForEach $mockPrincipalTypes {
                $parameters = @{
                    $PrincipalParameter = $mockPrincipals[$PrincipalParameter]
                }

                $result = @(Test-SqlDscServerPermission @parameters -Grant -Permission @() -ErrorAction 'Stop')

                $result.Count | Should-Be 1
                $result[0] | Should-BeTrue
            }

            It 'Should reject a nonempty desired set for <PrincipalParameter>' -ForEach $mockPrincipalTypes {
                $parameters = @{
                    $PrincipalParameter = $mockPrincipals[$PrincipalParameter]
                }

                $result = @(Test-SqlDscServerPermission @parameters -Grant -Permission ConnectSql -ErrorAction 'Stop')

                $result.Count | Should-Be 1
                $result[0] | Should-BeFalse
            }
        }

        Context 'When permissions exist but empty collection is desired' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerPermission -MockWith {
                    # Mock ServerPermissionInfo with ConnectSql permission in Grant state
                    $mockPermissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                    $mockPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                    $mockPermissionSet.ConnectSql = $true

                    $mockInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                    $mockInfo.PermissionState = 'Grant'
                    $mockInfo.PermissionType = $mockPermissionSet

                    $mockPermissionInfo += $mockInfo

                    return $mockPermissionInfo
                }

                Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                    return @(
                        [PSCustomObject] @{
                            State = 'Grant'
                            Permission = @('ConnectSql')
                        }
                    )
                }
            }

            It 'Should reject an empty desired set for <PrincipalParameter>' -ForEach $mockPrincipalTypes {
                $parameters = @{
                    $PrincipalParameter = $mockPrincipals[$PrincipalParameter]
                }

                $result = @(Test-SqlDscServerPermission @parameters -Grant -Permission @() -ErrorAction 'Stop')

                $result.Count | Should-Be 1
                $result[0] | Should-BeFalse
            }
        }
    }

    Context 'When using pipeline input' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'
            $mockServerRole = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList $mockServerObject, 'TestRole'

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                # Mock ServerPermissionInfo with ConnectSql permission in Grant state
                $mockPermissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                $mockPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockPermissionSet.ConnectSql = $true

                $mockInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockInfo.PermissionState = 'Grant'
                $mockInfo.PermissionType = $mockPermissionSet

                $mockPermissionInfo += $mockInfo

                return $mockPermissionInfo
            }

            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                return @(
                    [PSCustomObject] @{
                        State = 'Grant'
                        Permission = @('ConnectSql')
                    }
                )
            }
        }

        It 'Should accept Login from pipeline' {
            InModuleScope -Parameters @{
                mockLogin = $mockLogin
            } -ScriptBlock {
                $result = $mockLogin | Test-SqlDscServerPermission -Grant -Permission ConnectSql

                $result | Should-BeTrue
            }
        }

        It 'Should accept ServerRole from pipeline' {
            InModuleScope -Parameters @{
                mockServerRole = $mockServerRole
            } -ScriptBlock {
                $result = $mockServerRole | Test-SqlDscServerPermission -Grant -Permission ConnectSql

                $result | Should-BeTrue
            }
        }
    }

    Context 'When testing ExactMatch parameter functionality' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $mockServerObject, 'TestUser'

            Mock -CommandName Get-SqlDscServerPermission -MockWith {
                # Mock ServerPermissionInfo with multiple permissions
                $mockPermissionInfo = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

                $mockPermissionSet = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionSet'
                $mockPermissionSet.AlterAnyEndpoint = $true
                $mockPermissionSet.AlterAnyAvailabilityGroup = $true

                $mockInfo = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerPermissionInfo'
                $mockInfo.PermissionState = 'Grant'
                $mockInfo.PermissionType = $mockPermissionSet

                $mockPermissionInfo += $mockInfo

                return $mockPermissionInfo
            }

            Mock -CommandName ConvertTo-SqlDscServerPermission -MockWith {
                return @(
                    [PSCustomObject] @{
                        State = 'Grant'
                        Permission = @('AlterAnyEndpoint', 'AlterAnyAvailabilityGroup')
                    }
                    [PSCustomObject] @{
                        State = 'GrantWithGrant'
                        Permission = @()
                    }
                    [PSCustomObject] @{
                        State = 'Deny'
                        Permission = @()
                    }
                )
            }
        }

        It 'Should return <Expected> when requesting permission <RequestedPermission> with ExactMatch <ExactMatch>' -ForEach @(
            @{
                RequestedPermission = @('AlterAnyEndpoint')
                ExactMatch          = $false
                Expected            = $true
                Description         = 'Should return true when testing for subset without ExactMatch'
            }
            @{
                RequestedPermission = @('AlterAnyEndpoint')
                ExactMatch          = $true
                Expected            = $false
                Description         = 'Should return false when testing for subset with ExactMatch'
            }
            @{
                RequestedPermission = @('AlterAnyEndpoint', 'AlterAnyAvailabilityGroup')
                ExactMatch          = $false
                Expected            = $true
                Description         = 'Should return true when testing for exact match without ExactMatch'
            }
            @{
                RequestedPermission = @('AlterAnyEndpoint', 'AlterAnyAvailabilityGroup')
                ExactMatch          = $true
                Expected            = $true
                Description         = 'Should return true when testing for exact match with ExactMatch'
            }
        ) {
            InModuleScope -Parameters @{
                mockLogin           = $mockLogin
                RequestedPermission = $RequestedPermission
                ExactMatch          = $ExactMatch
                Expected            = $Expected
                Description         = $Description
            } -ScriptBlock {
                $testParameters = @{
                    Login      = $mockLogin
                    Grant      = $true
                    Permission = $RequestedPermission
                }

                if ($ExactMatch)
                {
                    $testParameters['ExactMatch'] = $true
                }

                $result = Test-SqlDscServerPermission @testParameters

                $result | Should-Be $Expected -Because $Description
            }
        }
    }
}
