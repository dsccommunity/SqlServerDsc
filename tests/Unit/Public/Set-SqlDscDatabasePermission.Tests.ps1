[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabasePermission' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Set-SqlDscDatabasePermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscDatabasePermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-DatabaseName] <string> [-Name] <string> [-State] <string> [-Permission] <DatabasePermissionSet> [-WithGrant] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscDatabasePermission'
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

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscDatabasePermission').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Set-SqlDscDatabasePermission'
            MockParameterName  = 'State'
            MockExpectedValues = @('Grant', 'Deny', 'Revoke')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    Context 'When Test-SqlDscIsDatabasePrincipal fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockServer.Databases.Add($mockDatabase)
            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscDatabasePermission -ServerObject $mockServer -Name 'Sales' -DatabaseName 'Sales' -State Grant -Permission ([Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()) -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the database name lookup fails' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsDatabasePrincipal
        }

        It 'Should propagate the lookup failure before checking the principal' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Databases.MockNamedLookupException = [System.InvalidOperationException]::new('Database name lookup failed')
            $parameters = @{
                ServerObject = $mockServer
                DatabaseName = 'Inventory'
                Name         = 'Sales'
                State        = 'Grant'
                Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()
                ErrorAction  = 'Stop'
            }

            $failure = { Set-SqlDscDatabasePermission @parameters } | Should-Throw

            $failure.Exception.GetBaseException() | Should-BeSame $mockServer.Databases.MockNamedLookupException
            $mockServer.Databases.NamedLookupCalls | Should-Be 1
            Should-NotInvoke -CommandName Test-SqlDscIsDatabasePrincipal
        }
    }

    Context 'When no databases exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return $null
                } -PassThru -Force

            $script:mockDefaultParameters = @{
                DatabaseName = 'MissingDatabase'
                Name         = 'KnownUser'
                State        = 'Grant'
                Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()
            }
        }

        It 'Should throw the correct error' {
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.DatabasePermission_MissingDatabase
            }

            $null = { Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'MissingDatabase')
        }
    }

    Context 'When the specified database does not exist among existing database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'AdventureWorks' -PassThru -Force
                    }
                } -PassThru -Force

            $script:mockDefaultParameters = @{
                DatabaseName = 'MissingDatabase'
                Name         = 'KnownUser'
                State        = 'Grant'
                Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()
            }
        }


        It 'Should throw the correct error' {
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.DatabasePermission_MissingDatabase
            }

            $null = { Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'MissingDatabase')
        }
    }

    Context 'When the database principal does not exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'AdventureWorks' = New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'AdventureWorks' -PassThru -Force
                    }
                } -PassThru -Force

            Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                return $false
            }

            $script:mockDefaultParameters = @{
                DatabaseName = 'AdventureWorks'
                Name         = 'UnknownUser'
                State        = 'Grant'
                Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet]::new()
            }
        }

        It 'Should throw the correct error' {
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.DatabasePermission_MissingPrincipal
            }

            $null = { Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'UnknownUser', 'AdventureWorks')
        }
    }

    Context 'When the database principal exist' {
        Context 'When using parameter Confirm with value $false' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Deny' -Value {
                                    $script:mockMethodDenyCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Deny'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodDenyCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodDenyCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Deny' -Value {
                                    $script:mockMethodDenyCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Force        = $true
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Deny'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodDenyCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodDenyCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Deny' -Value {
                                    $script:mockMethodDenyCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    WhatIf       = $true
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Deny'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodDenyCallCount = 0
            }

            It 'Should not call the mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodDenyCallCount | Should-Be 0
            }
        }

        Context 'When permission should be granted' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Grant' -Value {
                                    $script:mockMethodGrantCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Grant'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodGrantCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodGrantCallCount | Should-Be 1
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should call the correct mocked method' {
                    $null = $mockServerObject | Set-SqlDscDatabasePermission @mockDefaultParameters

                    $script:mockMethodGrantCallCount | Should-Be 1
                }
            }
        }

        Context 'When permission should be granted and using parameter WithGrant' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Grant' -Value {
                                    param
                                    (
                                        [Parameter()]
                                        $Permission,

                                        [Parameter()]
                                        $Name,

                                        [Parameter()]
                                        $WithGrant
                                    )

                                    if ($WithGrant)
                                    {
                                        $script:mockMethodGrantUsingWithGrantCallCount += 1
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Grant'
                    WithGrant    = $true
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodGrantUsingWithGrantCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodGrantUsingWithGrantCallCount | Should-Be 1
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should call the correct mocked method' {
                    $null = $mockServerObject | Set-SqlDscDatabasePermission @mockDefaultParameters

                    $script:mockMethodGrantUsingWithGrantCallCount | Should-Be 1
                }
            }
        }

        Context 'When permission should be revoked' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Revoke' -Value {
                                    $script:mockMethodRevokeCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Revoke'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodRevokeCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodRevokeCallCount | Should-Be 1
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should call the correct mocked method' {
                    $null = $mockServerObject | Set-SqlDscDatabasePermission @mockDefaultParameters

                    $script:mockMethodRevokeCallCount | Should-Be 1
                }
            }
        }

        Context 'When permission should be revoked and using parameter WithGrant' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Revoke' -Value {
                                    param
                                    (
                                        [Parameter()]
                                        $Permission,

                                        [Parameter()]
                                        $Name,

                                        [Parameter()]
                                        $RevokeGrant,

                                        [Parameter()]
                                        $Cascade
                                    )

                                    if (-not $RevokeGrant -and $Cascade)
                                    {
                                        $script:mockMethodRevokeUsingWithGrantCallCount += 1
                                    }
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Revoke'
                    WithGrant    = $true
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodRevokeUsingWithGrantCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodRevokeUsingWithGrantCallCount | Should-Be 1
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should call the correct mocked method' {
                    $null = $mockServerObject | Set-SqlDscDatabasePermission @mockDefaultParameters

                    $script:mockMethodGrantUsingWithGrantCallCount | Should-Be 1
                }
            }
        }

        Context 'When permission should be denied' {
            BeforeAll {
                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = New-Object -TypeName Object |
                                Add-Member -MemberType 'NoteProperty' -Name Name -Value 'AdventureWorks' -PassThru |
                                Add-Member -MemberType 'ScriptMethod' -Name 'Deny' -Value {
                                    $script:mockMethodDenyCallCount += 1
                                } -PassThru -Force
                        }
                    } -PassThru -Force

                Mock -CommandName Test-SqlDscIsDatabasePrincipal -MockWith {
                    return $true
                }

                $script:mockDefaultParameters = @{
                    Confirm      = $false
                    DatabaseName = 'AdventureWorks'
                    Name         = 'Zebes\SamusAran'
                    State        = 'Deny'
                    Permission   = [Microsoft.SqlServer.Management.Smo.DatabasePermissionSet] @{
                        Connect = $true
                    }
                }
            }

            BeforeEach {
                $script:mockMethodDenyCallCount = 0
            }

            It 'Should call the correct mocked method' {
                $null = Set-SqlDscDatabasePermission -ServerObject $mockServerObject @mockDefaultParameters

                $script:mockMethodDenyCallCount | Should-Be 1
            }

            Context 'When passing ServerObject over the pipeline' {
                It 'Should call the correct mocked method' {
                    $null = $mockServerObject | Set-SqlDscDatabasePermission @mockDefaultParameters

                    $script:mockMethodDenyCallCount | Should-Be 1
                }
            }

            Context 'When passing WithGrant' {
                BeforeAll {
                    Mock -CommandName Write-Warning
                }

                It 'Should output the correct warning message and return the correct values' {
                    $mockWarningMessage = InModuleScope -ScriptBlock {
                        $script:localizedData.DatabasePermission_IgnoreWithGrantForStateDeny
                    }

                    $null = $mockServerObject | Set-SqlDscDatabasePermission -WithGrant @mockDefaultParameters

                    $script:mockMethodDenyCallCount | Should-Be 1

                    Should-Invoke -CommandName 'Write-Warning' -ParameterFilter {
                        $Message -eq $mockWarningMessage
                    }
                }
            }
        }
    }
}
