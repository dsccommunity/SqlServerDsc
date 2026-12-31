[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlPermission'

    $exportScenarios = @(
        @{
            Scope     = 'all visible assignments'
            Principal = ''
        }
        @{
            Scope     = 'the named login'
            Principal = 'Login'
        }
        @{
            Scope     = 'the named server role'
            Principal = 'Role'
        }
    )

    $rejectedFilters = @(
        @{
            Property = 'Name'
            Value    = ' '
            ErrorId  = 'SRB0008'
        }
        @{
            Property = 'PermissionToInclude'
            Value    = @(
                @{
                    State      = 'Grant'
                    Permission = @('ConnectSql')
                }
            )
            ErrorId  = 'SRB0009'
        }
    )
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlPermission'
    $resourceName = "SqlServerDsc/$script:dscResourceFriendlyName"
    $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $server = $null

        Import-Module -Name 'SqlServerDsc' -ErrorAction 'Stop'
        $serverName = Get-ComputerName -ErrorAction 'Stop'
        $instanceName = 'DSCSQLTEST'
        # SqlAdmin is a public test account provisioned in the isolated CI environment.
        $ciCredential = [PSCredential]::new(
            'SqlAdmin',
            (ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force)
        )
        $credentialInput = @{
            username = $ciCredential.UserName
            password = $ciCredential.GetNetworkCredential().Password
        }
        $server = Connect-SqlDscDatabaseEngine -InstanceName $instanceName -Credential $ciCredential -StatementTimeout 30 -ErrorAction 'Stop'
    }

    AfterAll {
        if ($server)
        {
            Disconnect-SqlDscDatabaseEngine -ServerObject $server -Force -ErrorAction 'Stop'
        }
    }

    Context 'When SQL Server has explicit login and role assignments' {
        BeforeAll {
            $restoreDefaultService = $false
            $createdPrincipals = [System.Collections.Generic.List[System.Collections.Hashtable]]::new()

            $principalSuffix = [System.Guid]::NewGuid().ToString('N')
            $principalNames = @{
                Login     = "DscPermissionLogin_$principalSuffix"
                Role      = "DscPermissionRole_$principalSuffix"
                Unrelated = "DscPermissionOther_$principalSuffix"
                Empty     = "DscPermissionEmpty_$principalSuffix"
            }
            # Installation stops the default instance. Local discovery uses both instances.
            if ((Get-Service -Name 'MSSQLSERVER' -ErrorAction 'Stop').Status -eq 'Stopped')
            {
                $restoreDefaultService = $true
                Start-Service -Name 'MSSQLSERVER' -ErrorAction 'Stop'
            }

            $logins = $server.get_Logins()
            $logins.Refresh()
            if ($null -ne $logins.get_Item($principalNames.Login))
            {
                throw 'The generated test login already exists.'
            }

            $newLoginParameters = @{
                ServerObject   = $server
                Name           = $principalNames.Login
                SqlLogin       = $true
                SecurePassword = ConvertTo-SecureString -String 'P@ssw0rd123!' -AsPlainText -Force
                Force          = $true
                ErrorAction    = 'Stop'
            }
            $createdPrincipals.Add(@{
                Name       = $principalNames.Login
                Collection = $logins
            })
            $null = New-SqlDscLogin @newLoginParameters

            $roles = $server.get_Roles()
            foreach ($roleName in @($principalNames.Role, $principalNames.Unrelated, $principalNames.Empty))
            {
                $roles.Refresh()
                if ($null -ne $roles.get_Item($roleName))
                {
                    throw 'A generated test role already exists.'
                }

                $createdPrincipals.Add(@{
                    Name       = $roleName
                    Collection = $roles
                })
                $null = New-SqlDscRole -ServerObject $server -Name $roleName -Force -ErrorAction 'Stop'
            }

            $connectSql = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $connectSql.ConnectSql = $true
            $viewServerState = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $viewServerState.ViewServerState = $true
            $alterAnyEndpoint = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $alterAnyEndpoint.AlterAnyEndpoint = $true
            $createEndpoint = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $createEndpoint.CreateEndpoint = $true
            $viewAnyDefinition = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $viewAnyDefinition.ViewAnyDefinition = $true

            $server.Grant($connectSql, $principalNames.Login)
            $server.Grant($viewServerState, $principalNames.Login, $true)
            $server.Deny($alterAnyEndpoint, $principalNames.Login)
            $server.Grant($createEndpoint, $principalNames.Role)
            $server.Grant($viewAnyDefinition, $principalNames.Unrelated)

            $expectedAssignments = @{
                $principalNames.Login      = @('Grant/ConnectSql', 'GrantWithGrant/ViewServerState', 'Deny/AlterAnyEndpoint')
                $principalNames.Role       = @('Grant/CreateEndpoint')
                $principalNames.Unrelated  = @('Grant/ViewAnyDefinition')
            }
        }

        It 'Should advertise get, test, set and export for SqlPermission in the adapted resource manifest' {
            $module = Get-Module -Name 'SqlServerDsc'
            $manifestPath = Join-Path -Path $module.ModuleBase -ChildPath 'SqlServerDsc.SqlPermission.dsc.adaptedResource.json'

            $manifest = Get-Content -LiteralPath $manifestPath -Raw -ErrorAction 'Stop' |
                ConvertFrom-Json -ErrorAction 'Stop'

            $manifest.type | Should-Be $resourceName
            $manifest.capabilities | Should-BeCollection -Expected @('get', 'test', 'set', 'export') -IgnoreOrder
        }

        It 'Should export <Scope> and accept the serialized settings as desired state' -ForEach $exportScenarios {
            $filter = @{ Credential = $credentialInput }
            $expectedNames = @($expectedAssignments.Keys)

            if ($Principal)
            {
                $filter.ServerName = $serverName
                $filter.InstanceName = $instanceName
                $filter.Name = $principalNames[$Principal]
                $expectedNames = @($filter.Name)
            }

            $inputJson = $filter | ConvertTo-Json -Compress
            $outputJson = $inputJson | dsc --trace-level trace resource export @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'

            if ($Principal)
            {
                $document.resources | Should-BeCollection -Count 1
            }

            $document.resources | Should-All -FilterScript { $_.type -eq $resourceName }
            $document.resources | Should-All -FilterScript {
                $null -eq $_.properties.credential -and $null -eq $_.properties.port -and
                    [System.String]::IsNullOrEmpty($_.properties.protocol)
            }

            $testEntries = @($document.resources | Where-Object -FilterScript {
                $_.properties.instanceName -eq $instanceName -and $_.properties.name -in $principalNames.Values
            })
            $testNames = @($testEntries | ForEach-Object -Process { $_.properties.name })
            $testNames | Should-BeCollection -Expected $expectedNames -IgnoreOrder

            foreach ($testEntry in $testEntries)
            {
                $settings = $testEntry.properties
                $storedName = $expectedNames.Where({ $_ -eq $settings.name })[0]
                $settings.name | Should-BeString $storedName -CaseSensitive
                $settings.serverName | Should-Be $serverName
                $settings.instanceName | Should-Be $instanceName
                $settings.permission | Should-BeNull
                $settings.permissionToExclude | Should-BeNull

                $assignments = foreach ($group in $settings.permissionToInclude)
                {
                    foreach ($permission in $group.Permission)
                    {
                        "$($group.State)/$permission"
                    }
                }

                $expected = $expectedAssignments[$settings.name]
                $assignments | Should-BeCollection -Expected $expected -IgnoreOrder
                $settings.permissionToInclude | Should-BeCollection -Count $expected.Count

                # Omit unset values that the adapter can include as JSON null.
                $desired = @{}
                foreach ($property in $settings.PSObject.Properties)
                {
                    if ($null -ne $property.Value)
                    {
                        $desired[$property.Name] = $property.Value
                    }
                }

                $desired.credential = $credentialInput
                $desiredJson = $desired | ConvertTo-Json -Depth 10 -Compress
                $testJson = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
                $dscExitCode = $LASTEXITCODE

                $dscExitCode | Should-Be 0
                $testResult = $testJson | ConvertFrom-Json -ErrorAction 'Stop'
                $testResult.inDesiredState | Should-BeTrue
            }
        }

        It 'Should reject an invalid <Property> filter before reading permissions' -ForEach $rejectedFilters {
            $filter = @{
                InstanceName = $instanceName
            }
            $filter[$Property] = $Value
            $filterJson = $filter | ConvertTo-Json -Depth 10 -Compress

            $PSNativeCommandUseErrorActionPreference = $false
            $diagnostics = $filterJson |
                dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-NotBe 0
            $diagnostics -join [System.Environment]::NewLine |
                Should-MatchString ('(?m)^(?=.*"level"\s*:\s*"ERROR").*{0}' -f $ErrorId)
        }

        AfterAll {
            $cleanupErrors = [System.Collections.Generic.List[System.Exception]]::new()

            if ($server)
            {
                for ($index = $createdPrincipals.Count - 1; $index -ge 0; $index--)
                {
                    $entry = $createdPrincipals[$index]
                    $collection = $entry.Collection

                    try
                    {
                        $collection.Refresh()
                        $principal = $collection.get_Item($entry.Name)

                        if ($null -ne $principal)
                        {
                            $principal.Drop()
                        }
                    }
                    catch
                    {
                        $cleanupErrors.Add($_.Exception)
                    }

                    try
                    {
                        $collection.Refresh()

                        if ($null -ne $collection.get_Item($entry.Name))
                        {
                            throw "The test principal '$($entry.Name)' still exists after cleanup."
                        }
                    }
                    catch
                    {
                        $cleanupErrors.Add($_.Exception)
                    }
                }
            }

            if ($restoreDefaultService)
            {
                try
                {
                    Stop-Service -Name 'MSSQLSERVER' -Force -ErrorAction 'Stop'
                }
                catch
                {
                    $cleanupErrors.Add($_.Exception)
                }
            }

            if ($cleanupErrors.Count -gt 0)
            {
                throw [System.AggregateException]::new('Could not restore the permission export test environment.', $cleanupErrors)
            }
        }
    }

    Context 'When a server role has drifted from its exported permissions' {
        BeforeAll {
            $replayRoleName = $null
            $roles = $server.get_Roles()
            $roleSuffix = [System.Guid]::NewGuid().ToString('N')
            $candidateRoleName = "DscPermissionReplay_$roleSuffix"

            $roles.Refresh()

            if ($null -ne $roles.get_Item($candidateRoleName))
            {
                throw 'The generated replay role already exists.'
            }

            $replayRoleName = $candidateRoleName
            $null = New-SqlDscRole -ServerObject $server -Name $replayRoleName -Force -ErrorAction 'Stop'

            $createEndpoint = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $createEndpoint.CreateEndpoint = $true
            $viewAnyDefinition = [Microsoft.SqlServer.Management.Smo.ServerPermissionSet]::new()
            $viewAnyDefinition.ViewAnyDefinition = $true

            $server.Grant($createEndpoint, $replayRoleName)
        }

        It 'Should restore a listed assignment and preserve a separate grant on reapplication' {
            $filter = @{
                InstanceName = $instanceName
                Name         = $replayRoleName
                Credential   = $credentialInput
            } | ConvertTo-Json -Compress

            $outputJson = $filter | dsc --trace-level trace resource export @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $document.resources | Should-BeCollection -Count 1
            $document.resources[0].type | Should-Be $resourceName

            $settings = $document.resources[0].properties
            $settings.name | Should-BeString $replayRoleName -CaseSensitive
            $settings.serverName | Should-Be $serverName
            $settings.instanceName | Should-Be $instanceName
            $settings.permissionToInclude | Should-BeCollection -Count 1
            $settings.permissionToInclude[0].state | Should-Be 'Grant'
            $settings.permissionToInclude[0].permission | Should-BeCollection -Expected @('CreateEndpoint')

            # Omit unset values that the adapter can include as JSON null.
            $desired = @{}
            foreach ($property in $settings.PSObject.Properties)
            {
                if ($null -ne $property.Value)
                {
                    $desired[$property.Name] = $property.Value
                }
            }

            $desired.credential = $credentialInput
            $desiredJson = $desired | ConvertTo-Json -Depth 10 -Compress

            $server.Grant($viewAnyDefinition, $replayRoleName)
            $server.Revoke($createEndpoint, $replayRoleName)
            $before = $server.EnumServerPermissions($replayRoleName)
            $before | Should-BeCollection -Count 1
            [System.String] $before[0].PermissionState | Should-Be 'Grant'
            $before[0].PermissionType.ViewAnyDefinition | Should-BeTrue

            $outputJson = $desiredJson | dsc --trace-level trace resource get @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $currentState = ($outputJson | ConvertFrom-Json -ErrorAction 'Stop').actualState
            $currentState.name | Should-BeString $replayRoleName -CaseSensitive
            $currentState.serverName | Should-Be $serverName
            $currentState.instanceName | Should-Be $instanceName
            $currentGrants = $currentState.permission | Where-Object -FilterScript { $_.state -eq 'Grant' }
            $currentGrants.permission | Should-BeCollection -Expected @('ViewAnyDefinition')

            $testJson = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $testResult = $testJson | ConvertFrom-Json -ErrorAction 'Stop'
            $testResult.inDesiredState | Should-BeFalse

            $outputJson = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $afterState = ($outputJson | ConvertFrom-Json -ErrorAction 'Stop').afterState
            $afterState.name | Should-BeString $replayRoleName -CaseSensitive
            $afterState.serverName | Should-Be $serverName
            $afterState.instanceName | Should-Be $instanceName
            $includedGrants = $afterState.permissionToInclude | Where-Object -FilterScript { $_.state -eq 'Grant' }
            $includedGrants.permission | Should-ContainCollection 'CreateEndpoint'

            $restored = $server.EnumServerPermissions($replayRoleName)
            $restored | Should-BeCollection -Count 2
            $restored | Should-All -FilterScript { $_.PermissionState -eq 'Grant' }
            $restored | Should-Any -FilterScript { $_.PermissionType.CreateEndpoint }
            $restored | Should-Any -FilterScript { $_.PermissionType.ViewAnyDefinition }

            $testJson = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $testResult = $testJson | ConvertFrom-Json -ErrorAction 'Stop'
            $testResult.inDesiredState | Should-BeTrue

            $outputJson = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
            $dscExitCode = $LASTEXITCODE

            $dscExitCode | Should-Be 0
            $afterState = ($outputJson | ConvertFrom-Json -ErrorAction 'Stop').afterState
            $afterState.name | Should-BeString $replayRoleName -CaseSensitive
            $afterState.serverName | Should-Be $serverName
            $afterState.instanceName | Should-Be $instanceName
            $includedGrants = $afterState.permissionToInclude | Where-Object -FilterScript { $_.state -eq 'Grant' }
            $includedGrants.permission | Should-ContainCollection 'CreateEndpoint'

            $after = $server.EnumServerPermissions($replayRoleName)
            $after | Should-BeCollection -Count 2
            Compare-Object -ReferenceObject $restored -DifferenceObject $after -Property @(
                'Grantee', 'PermissionState', { $_.PermissionType.ToString() }
            ) | Should-BeNull
        }

        AfterAll {
            if ($replayRoleName)
            {
                $cleanupErrors = [System.Collections.Generic.List[System.Exception]]::new()

                try
                {
                    $roles.Refresh()
                    $role = $roles.get_Item($replayRoleName)

                    if ($null -ne $role)
                    {
                        $role.Drop()
                    }
                }
                catch
                {
                    $cleanupErrors.Add($_.Exception)
                }

                try
                {
                    $roles.Refresh()

                    if ($null -ne $roles.get_Item($replayRoleName))
                    {
                        throw 'The temporary replay role still exists after cleanup.'
                    }
                }
                catch
                {
                    $cleanupErrors.Add($_.Exception)
                }

                if ($cleanupErrors.Count -gt 0)
                {
                    throw [System.AggregateException]::new('Could not remove the temporary replay role.', $cleanupErrors)
                }
            }
        }
    }
}
