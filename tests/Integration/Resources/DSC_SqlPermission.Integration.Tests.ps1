[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

BeforeDiscovery {
    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlPermission'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlPermission'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

# Use a separate Describe because CreateLogin requires SQL Server 2022 or later.
Describe 'SqlPermission' -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    Context 'When a server role requires the CreateLogin permission' {
        BeforeAll {
            $serverObject = $null
            $roleName = $null

            Import-Module -Name 'SqlServerDsc' -ErrorAction 'Stop'

            $serverName = Get-ComputerName -ErrorAction 'Stop'
            $instanceName = $ConfigurationData.AllNodes.InstanceName
            $password = ConvertTo-SecureString -String $ConfigurationData.AllNodes.Password -AsPlainText -Force
            $credential = [System.Management.Automation.PSCredential]::new(
                $ConfigurationData.AllNodes.UserName,
                $password
            )
            $connectionParameters = @{
                ServerName   = $serverName
                InstanceName = $instanceName
                Credential   = $credential
                ErrorAction  = 'Stop'
            }

            $serverObject = Connect-SqlDscDatabaseEngine @connectionParameters

            # SQLPS can load a version of SMO that predates CreateLogin.
            $skipCreateLogin = $env:TEST_SMO_PROVIDER -eq 'SQLPS' -and
                $null -eq [Microsoft.SqlServer.Management.Smo.ServerPermissionSet].GetProperty('CreateLogin')

            if ($skipCreateLogin)
            {
                return
            }

            $newRoleName = 'DscCreateLogin_{0}' -f [System.Guid]::NewGuid().ToString('N')
            $serverObject.Roles.Refresh()

            if ($serverObject.Roles.Contains($newRoleName))
            {
                throw "The test server role '$newRoleName' already exists."
            }

            $roleName = $newRoleName
            $null = New-SqlDscRole -ServerObject $serverObject -Name $roleName -Force -ErrorAction 'Stop'

            $permissionParameters = @{
                ClientOnly  = $true
                Namespace   = 'root/Microsoft/Windows/DesiredStateConfiguration'
                ClassName   = 'ServerPermission'
                ErrorAction = 'Stop'
                Property    = @{
                    State      = 'Grant'
                    Permission = [System.String[]] @('CreateLogin')
                }
            }
            $permission = New-CimInstance @permissionParameters
            $resourceParameters = @{
                ModuleName  = 'SqlServerDsc'
                Name        = 'SqlPermission'
                ErrorAction = 'Stop'
                Property    = @{
                    ServerName          = $serverName
                    InstanceName        = $instanceName
                    Name                = $roleName
                    Credential          = $credential
                    PermissionToInclude = [Microsoft.Management.Infrastructure.CimInstance[]] @($permission)
                }
            }
        }

        It 'Should grant CreateLogin, read the grant back and preserve it on a second Set' {
            if ($skipCreateLogin)
            {
                Set-ItResult -Skipped -Because 'The SMO version installed by SQLPS does not expose CreateLogin.'
                return
            }

            $serverObject.EnumServerPermissions($roleName) | Should-BeCollection -Count 0
            $before = Invoke-DscResource @resourceParameters -Method Test
            $before.InDesiredState | Should-BeFalse

            $null = Invoke-DscResource @resourceParameters -Method Set

            $assignment = $serverObject.EnumServerPermissions($roleName)
            $assignment | Should-BeCollection -Count 1
            $assignment.Grantee | Should-Be $roleName
            [System.String] $assignment.PermissionState | Should-Be 'Grant'
            $assignment.PermissionType.CreateLogin | Should-BeTrue

            $convertedPermission = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $assignment -ErrorAction 'Stop'
            $convertedPermission.State | Should-Be 'Grant'
            $convertedPermission.Permission | Should-BeCollection -Expected @('CreateLogin')

            $convertedSet = ConvertFrom-SqlDscServerPermission -Permission $convertedPermission -ErrorAction 'Stop'
            $convertedSet.CreateLogin | Should-BeTrue
            $convertedSet.ToString() | Should-Be $assignment.PermissionType.ToString()

            $currentState = Invoke-DscResource @resourceParameters -Method Get
            $currentState.Name | Should-Be $roleName
            $grantState = $currentState.Permission.Where({ $_.State -eq 'Grant' })
            $grantState | Should-BeCollection -Count 1
            $grantState.Permission | Should-BeCollection -Expected @('CreateLogin')

            $after = Invoke-DscResource @resourceParameters -Method Test
            $after.InDesiredState | Should-BeTrue
            $null = Invoke-DscResource @resourceParameters -Method Set

            $assignment = $serverObject.EnumServerPermissions($roleName)
            $assignment | Should-BeCollection -Count 1
            $assignment.Grantee | Should-Be $roleName
            [System.String] $assignment.PermissionState | Should-Be 'Grant'
            $assignment.PermissionType.CreateLogin | Should-BeTrue
        }

        AfterAll {
            $cleanupErrors = @(
                if ($roleName)
                {
                    try
                    {
                        $serverObject.Roles.Refresh()
                        $role = $serverObject.Roles.get_Item($roleName)

                        if ($null -ne $role)
                        {
                            try
                            {
                                Remove-SqlDscRole -RoleObject $role -Force -ErrorAction 'Stop'
                            }
                            catch
                            {
                                $_.Exception
                            }

                            $serverObject.Roles.Refresh()

                            if ($serverObject.Roles.Contains($roleName))
                            {
                                throw "The test server role '$roleName' still exists after cleanup."
                            }
                        }
                    }
                    catch
                    {
                        $_.Exception
                    }
                }

                if ($serverObject)
                {
                    try
                    {
                        Disconnect-SqlDscDatabaseEngine -ServerObject $serverObject -Force -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $_.Exception
                    }
                }
            )

            if ($cleanupErrors.Count -gt 0)
            {
                throw [System.AggregateException]::new(
                    'Could not clean up the CreateLogin permission test.',
                    [System.Exception[]] $cleanupErrors
                )
            }
        }
    }
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Grant_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeCollection -Count 3
            $grantState.Permission | Should-ContainCollection 'ConnectSql'
            $grantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
            $grantState.Permission | Should-ContainCollection 'CreateEndpoint'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveGrant_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeCollection -Count 1
            $grantState.Permission | Should-ContainCollection 'ConnectSql'
            $grantState.Permission | Should-NotContainCollection 'AlterAnyAvailabilityGroup'
            $grantState.Permission | Should-NotContainCollection 'CreateEndpoint'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Deny_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeCollection -Count 1
            $grantState.Permission | Should-ContainCollection 'ConnectSql'

            $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })

            $denyState.State | Should-Be 'Deny'
            $denyState.Permission | Should-BeCollection -Count 2
            $denyState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'
            $denyState.Permission | Should-ContainCollection 'CreateEndpoint'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveDeny_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeCollection -Count 1
            $grantState.Permission | Should-ContainCollection 'ConnectSql'

            $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })

            $denyState.State | Should-Be 'Deny'
            <#
                Using '-HaveCount 0' does not work as it returns the error
                'Expected an empty collection, but got collection with size 1 @($null).'
                even though the array is empty (does not contain oen item that is $null).
                Probably due to issue: https://github.com/pester/Pester/issues/1000
            #>
            $denyState.Permission | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    <#
        These tests assumes that only permission left for test user 'User1' is
        a grant for permission 'ConnectSql'.
    #>

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role_Grant_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.Role1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeCollection -Count 2
            $grantState.Permission | Should-ContainCollection 'ViewServerState'
            $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role_RemoveGrant_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.Role1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role_Deny_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.Role1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeFalsy

            $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })

            $denyState.State | Should-Be 'Deny'
            $denyState.Permission | Should-BeCollection -Count 2
            $denyState.Permission | Should-ContainCollection 'ViewServerState'
            $denyState.Permission | Should-ContainCollection 'AlterAnyEndpoint'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role_RemoveDeny_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.Role1_Name
            $resourceCurrentState.Permission | Should-BeCollection -Count 3

            $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })

            $grantState.State | Should-Be 'Grant'
            $grantState.Permission | Should-BeFalsy

            $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })

            $denyState.State | Should-Be 'Deny'
            $denyState.Permission | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context 'When using Invoke-DscResource' {
        BeforeAll {
            <#
                Clear any configuration that was applied by a previous test so that
                the configuration is not enforced by LCM while the tests using
                Invoke-DscResource are run.
            #>
            Clear-DscLcmConfiguration

            $mockDefaultInvokeDscResourceParameters = @{
                ModuleName = $script:moduleName
                Name       = $script:dscResourceFriendlyName
                Verbose    = $true
            }

            $mockSqlCredential = [System.Management.Automation.PSCredential]::new(
                $ConfigurationData.AllNodes.UserName,
                ($ConfigurationData.AllNodes.Password | ConvertTo-SecureString -AsPlainText -Force)
            )

            $mockDefaultInvokeDscResourceProperty = @{
                ServerName   = $ConfigurationData.AllNodes.ServerName
                InstanceName = $ConfigurationData.AllNodes.InstanceName
                Name         = $ConfigurationData.AllNodes.User1_Name
                Credential   = $mockSqlCredential
            }

            $mockDefaultNewCimInstanceParameters = @{
                ClientOnly = $true
                Namespace = 'root/Microsoft/Windows/DesiredStateConfiguration'
                ClassName = 'ServerPermission'
            }
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        BeforeDiscovery {
            $missingPrincipalCases = @(
                @{ PermissionProperty = 'Permission' }
                @{ PermissionProperty = 'PermissionToInclude' }
                @{ PermissionProperty = 'PermissionToExclude' }
            )
        }

        Context 'When neither a login nor a server role exists with <PermissionProperty>' -ForEach $missingPrincipalCases {
            BeforeAll {
                $resourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()
                $resourceProperty.Name = 'MissingPrincipal_{0}' -f [System.Guid]::NewGuid().ToString('N')

                $permissions = @(
                    New-CimInstance @mockDefaultNewCimInstanceParameters -ErrorAction 'Stop' -Property @{
                        State      = 'Grant'
                        Permission = [System.String[]] @('ViewServerState')
                    }

                    if ($PermissionProperty -eq 'Permission')
                    {
                        foreach ($state in @('GrantWithGrant', 'Deny'))
                        {
                            New-CimInstance @mockDefaultNewCimInstanceParameters -ErrorAction 'Stop' -Property @{
                                State      = $state
                                Permission = [System.String[]] @()
                            }
                        }
                    }
                )

                $resourceProperty[$PermissionProperty] = [Microsoft.Management.Infrastructure.CimInstance[]] $permissions
                $resourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()
                $resourceParameters.Property = $resourceProperty
                $resourceParameters.ErrorAction = 'Stop'
            }

            It 'Should return no permissions' {
                $currentState = Invoke-DscResource @resourceParameters -Method Get

                $currentState.Name | Should-Be $resourceProperty.Name
                $currentState.Permission | Should-BeFalsy
                $currentState.PermissionToInclude | Should-BeFalsy
                $currentState.PermissionToExclude | Should-BeFalsy
            }

            It 'Should report that the desired state has not been reached' {
                $result = Invoke-DscResource @resourceParameters -Method Test

                $result.InDesiredState | Should-BeFalse
            }

            It 'Should stop if the principal is still missing at Set()' {
                $null = { Invoke-DscResource @resourceParameters -Method Set } | Should-Throw
            }
        }

        <#
            The tests will leave ConnectSql as granted permission.

            Test 1: Assigning the permissions ConnectSql, ViewServerState, and
                    AlterAnyEndpoint for the state Grant.
                    Testing: Adding permission for state Grant, and testing to handle
                    the permission ConnectSql that already exist from previous tests.

            Test 2: Assigning permission ControlServer and ViewServerState for the
                    state Deny, and permission ConnectSql for the state Grant.
                    Testing: Adding permission for state Deny. From previous test
                    the permission AlterAnyEndpoint will be revoked, and the permission
                    ViewServerState will be moved from Grant to Deny.

            Test 3: Assigning permission AlterAnyAvailabilityGroup for the state
                    GrantWithGrant, and permission ConnectSql for the state Grant.
                    Testing: Adding permission for state GrantWithGrant. From previous
                    test the permission ControlServer and ViewServerState will be
                    revoked.

            Test 4: Assigning permission ConnectSql for the state Grant.
                    Testing: From previous test the permission AlterAnyAvailabilityGroup
                    will be revoked.
        #>
        Context 'When assigning parameter Permission' {
            <#
                Test 1: Assigning the permissions ConnectSql, ViewServerState, and
                        AlterAnyEndpoint for the state Grant.
                        Testing: Adding permission for state Grant, and testing to handle
                        the permission ConnectSql that already exist from previous tests.
            #>
            Context 'When only specifying permissions for state Grant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.Permission = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ConnectSql',
                                'ViewServerState',
                                'AlterAnyEndpoint'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = [System.String[]] @()
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = [System.String[]] @()
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters


                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:Permission'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["ConnectSql","ViewServerState","AlterAnyEndpoint"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}], but was [{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters


                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 3
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'
                        $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }

            <#
                Test 2: Assigning permission ControlServer and ViewServerState for the state
                        Deny, and permission ConnectSql for the state Grant.
                        Testing: Adding permission for state Deny. From previous test
                        the permission AlterAnyEndpoint will be revoked, and the permission
                        ViewServerState will be moved from Grant to Deny.
            #>
            Context 'When specifying permissions for state Deny and Grant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.Permission = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ConnectSql'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = [System.String[]] @()
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = @(
                                'ControlServer',
                                'ViewServerState'
                            )
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 3
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'
                        $grantState.Permission | Should-ContainCollection 'AlterAnyEndpoint'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:Permission'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":["ControlServer","ViewServerState"]}], but was [{"State":"Grant","Permission":["AlterAnyEndpoint","ConnectSql","ViewServerState"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 2
                        $denyState.Permission | Should-ContainCollection 'ControlServer'
                        $denyState.Permission | Should-ContainCollection 'ViewServerState'

                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }

            <#
                Test 3: Assigning permission AlterAnyAvailabilityGroup for the state
                        GrantWithGrant, and permission ConnectSql for the state Grant.
                        Testing: Adding permission for state GrantWithGrant. From
                        previous test the permission ControlServer and ViewServerState
                        will be revoked.
            #>
            Context 'When only specifying permissions for state Grant and GrantWithGrant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.Permission = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ConnectSql'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = @(
                                'AlterAnyAvailabilityGroup'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = [System.String[]] @()
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 2
                        $denyState.Permission | Should-ContainCollection 'ControlServer'
                        $denyState.Permission | Should-ContainCollection 'ViewServerState'

                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:Permission'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":["AlterAnyAvailabilityGroup"]},{"State":"Deny","Permission":[]}], but was [{"State":"Deny","Permission":["ControlServer","ViewServerState"]},{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }

            <#
                Test 4: Assigning permission ConnectSql for the state Grant.
                        Testing: From previous test the permission AlterAnyAvailabilityGroup
                        will be revoked.
            #>
            Context 'When only specifying permissions for state Grant to revoke permission in state GrantWithGrant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.Permission = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ConnectSql'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = [System.String[]] @()
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = [System.String[]] @()
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:Permission'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property Permission should be [{"State":"Grant","Permission":["ConnectSql"]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}], but was [{"State":"GrantWithGrant","Permission":["AlterAnyAvailabilityGroup"]},{"State":"Grant","Permission":["ConnectSql"]},{"State":"Deny","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }
        }

        <#
            The tests for PermissionToExclude after this Context-block is dependent
            on that this test leaves the expected permission. If these tests for
            PermissionToInclude is changed, make sure the tests for PermissionToExclude
            is updated as necessary as well.

            Test 1: Assigning the permission ViewServerState to state Grant, and the
                    permission AlterAnyAvailabilityGroup to the state GrantWithGrant, and the
                    permission ControlServer to the state Deny.
                    Testing: Adding permission to all states, and testing to handle
                    the permission ConnectSql that already exist from previous tests.
        #>
        Context 'When assigning parameter PermissionToInclude' {
            # Test 1
            Context 'When only specifying permissions for state Grant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.PermissionToInclude = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ViewServerState'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = @(
                                'AlterAnyAvailabilityGroup'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = @(
                                'ControlServer'
                            )
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        # Property Permission
                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        # Property PermissionToInclude
                        $grantState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeFalsy

                        $grantWithGrantState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        # Property Reasons
                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:PermissionToInclude'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property PermissionToInclude should be [{"State":"Grant","Permission":["ViewServerState"]},{"State":"GrantWithGrant","Permission":["AlterAnyAvailabilityGroup"]},{"State":"Deny","Permission":["ControlServer"]}], but was [{"State":"Grant","Permission":[]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToExclude | Should-BeFalsy

                        # Property Permission
                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 2
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 1
                        $denyState.Permission | Should-ContainCollection 'ControlServer'

                        # Property PermissionToInclude
                        $grantState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'

                        $grantWithGrantState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.PermissionToInclude.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 1
                        $denyState.Permission | Should-ContainCollection 'ControlServer'

                        # Property Reasons
                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }
        }

        <#
            The tests will leave ConnectSql as granted permission for the principal.

            Test 1: Revoking the permission ViewServerState for state Grant, and the
                    permission AlterAnyAvailabilityGroup for the state GrantWithGrant, and the
                    permission ControlServer for the state Deny.
                    Testing: Revoking permission to all states, and testing that
                    the permission ConnectSql is left in state Grant.
        #>
        Context 'When assigning parameter PermissionToExclude' {
            # Test 1
            Context 'When only specifying permissions for state Grant' {
                BeforeAll {
                    $mockInvokeDscResourceProperty = $mockDefaultInvokeDscResourceProperty.Clone()

                    $mockInvokeDscResourceProperty.PermissionToExclude = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Grant'
                            Permission = @(
                                'ViewServerState'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'GrantWithGrant'
                            Permission = @(
                                'AlterAnyAvailabilityGroup'
                            )
                        })
                        (New-CimInstance @mockDefaultNewCimInstanceParameters -Property @{
                            State = 'Deny'
                            Permission = @(
                                'ControlServer'
                            )
                        })
                    )
                }

                Context 'When the system is not in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy

                        # Property Permission
                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 2
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 1
                        $denyState.Permission | Should-ContainCollection 'ControlServer'

                        # Property PermissionToExclude
                        $grantState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeFalsy

                        $grantWithGrantState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        # Property Reasons
                        $resourceCurrentState.Reasons | Should-BeCollection -Count 1
                        $resourceCurrentState.Reasons[0].Code | Should-Be 'SqlPermission:SqlPermission:PermissionToExclude'
                        $resourceCurrentState.Reasons[0].Phrase | Should-Be 'The property PermissionToExclude should be [{"State":"Grant","Permission":["ViewServerState"]},{"State":"GrantWithGrant","Permission":["AlterAnyAvailabilityGroup"]},{"State":"Deny","Permission":["ControlServer"]}], but was [{"State":"Grant","Permission":[]},{"State":"GrantWithGrant","Permission":[]},{"State":"Deny","Permission":[]}]'
                    }

                    It 'Should run method Test() and return the state as $false' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeFalse
                    }

                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }

                Context 'When the system is in the desired state' {
                    It 'Should run method Get() and return the correct values' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Get'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
                        $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
                        $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
                        $resourceCurrentState.Permission | Should-BeCollection -Count 3
                        $resourceCurrentState.PermissionToInclude | Should-BeFalsy

                        # Property Permission
                        $grantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ConnectSql'

                        $grantWithGrantState = $resourceCurrentState.Permission.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeFalsy

                        $denyState = $resourceCurrentState.Permission.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeFalsy

                        # Property PermissionToExclude
                        $grantState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'Grant' })
                        $grantState.State | Should-Be 'Grant'
                        $grantState.Permission | Should-BeCollection -Count 1
                        $grantState.Permission | Should-ContainCollection 'ViewServerState'

                        $grantWithGrantState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'GrantWithGrant' })
                        $grantWithGrantState.State | Should-Be 'GrantWithGrant'
                        $grantWithGrantState.Permission | Should-BeCollection -Count 1
                        $grantWithGrantState.Permission | Should-ContainCollection 'AlterAnyAvailabilityGroup'

                        $denyState = $resourceCurrentState.PermissionToExclude.Where({ $_.State -eq 'Deny' })
                        $denyState.State | Should-Be 'Deny'
                        $denyState.Permission | Should-BeCollection -Count 1
                        $denyState.Permission | Should-ContainCollection 'ControlServer'

                        # Property Reasons
                        $resourceCurrentState.Reasons | Should-BeFalsy
                    }

                    It 'Should run method Test() and return the state as $true' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Test'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.InDesiredState | Should-BeTrue
                    }

                    <#
                        This test is meant to validate that method Set() also evaluates
                        the current state against the desired state, and if they match
                        the Set() method returns without calling Set-SqlDscServerPermission
                        to change permissions.

                        It is not possible to validate that Set-SqlDscServerPermission
                        is not call since it is not possible to mock the command in
                        the session when LCM runs (which Invoke-DscResource invokes).
                        There are no other indications that can be caught to validate
                        this, unless looking for the verbose output that says that
                        all properties are in desired state.
                    #>
                    It 'Should run method Set() without throwing and not require reboot' {
                        $mockInvokeDscResourceParameters = $mockDefaultInvokeDscResourceParameters.Clone()

                        $mockInvokeDscResourceParameters.Method = 'Set'
                        $mockInvokeDscResourceParameters.Property = $mockInvokeDscResourceProperty

                        $script:resourceCurrentState = Invoke-DscResource @mockInvokeDscResourceParameters

                        $resourceCurrentState.RebootRequired | Should-BeFalse
                    }
                }
            }
        }
    }
}
