<#
    .SYNOPSIS
        Unit test for SqlDatabase DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $stateCases = @(
        @{
            CurrentState = 'Absent'
            DesiredState = 'Present'
            Options      = @{ RecoveryModel = 'Simple' }
            Scenario     = 'RecoveryModel'
        }
        @{
            CurrentState = 'Absent'
            DesiredState = 'Absent'
            Options      = @{}
            Scenario     = 'keys only'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Absent'
            Options      = @{}
            Scenario     = 'keys only'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Present'
            Options      = @{ RecoveryModel = 'Simple' }
            Scenario     = 'RecoveryModel'
        }
        @{
            CurrentState = 'Absent'
            DesiredState = 'Absent'
            Options      = @{ RecoveryModel = 'Simple' }
            Scenario     = 'RecoveryModel'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Absent'
            Options      = @{ RecoveryModel = 'Simple' }
            Scenario     = 'RecoveryModel'
        }
    )
}

BeforeAll {
    $initializeMockResource = {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

        if ($CurrentState -eq 'Present')
        {
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'TestDatabase')
            $mockDatabase.RecoveryModel = 'Simple'
            $mockServer.Databases.Add($mockDatabase)
        }

        $mockProperties = @{
            Name         = 'TestDatabase'
            InstanceName = 'NamedInstance'
            Ensure       = $DesiredState
        }

        $script:mockResource = [SqlDatabase] ($mockProperties + $Options)
        $script:mockResource.SqlServerObject = $mockServer
    }
}

Describe 'SqlDatabase' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                $null = [SqlDatabase]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                $instance = [SqlDatabase]::new()
                $instance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                $instance = [SqlDatabase]::new()
                $instance.GetType().Name | Should-Be 'SqlDatabase'
            }
        }
    }
}

Describe 'SqlDatabase\Get()' -Tag 'Get' {
    Context 'When the system is in the desired state' {
        Context 'When the database exists with default values' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlDatabaseInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Name          = 'TestDatabase'
                                InstanceName  = 'NamedInstance'
                                ServerName    = Get-ComputerName
                                Collation     = 'SQL_Latin1_General_CP1_CI_AS'
                                RecoveryModel = 'Full'
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabaseInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'TestDatabase'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy
                    $currentState.Reasons | Should-BeFalsy
                    $currentState.Collation | Should-Be 'SQL_Latin1_General_CP1_CI_AS'
                    $currentState.RecoveryModel | Should-Be 'Full'
                }
            }

            Context 'When using parameter Credential' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlDatabaseInstance.Credential = [System.Management.Automation.PSCredential]::new(
                            'MyCredentialUserName',
                            [SecureString]::new()
                        )

                        <#
                            This mocks the method GetCurrentState().

                            Method Get() will call the base method Get() which will
                            call back to the derived class method GetCurrentState()
                            to get the result to return from the derived method Get().
                        #>
                        $script:mockSqlDatabaseInstance |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                                return [System.Collections.Hashtable] @{
                                    Name         = 'TestDatabase'
                                    InstanceName = 'NamedInstance'
                                    ServerName   = Get-ComputerName
                                    Credential   = $this.Credential
                                }
                            } -PassThru |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                                return
                            }
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        $currentState = $script:mockSqlDatabaseInstance.Get()

                        $currentState.InstanceName | Should-Be 'NamedInstance'
                        $currentState.Name | Should-Be 'TestDatabase'
                        $currentState.ServerName | Should-Be (Get-ComputerName)
                        $currentState.Reasons | Should-BeFalsy

                        $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])
                        $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'
                    }
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When property Collation has the wrong value' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        Collation    = 'Finnish_Swedish_CI_AS'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlDatabaseInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Name         = 'TestDatabase'
                                InstanceName = 'NamedInstance'
                                ServerName   = Get-ComputerName
                                Collation    = 'SQL_Latin1_General_CP1_CI_AS'
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $currentState = $script:mockSqlDatabaseInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'TestDatabase'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy

                    $currentState.Collation | Should-Be 'SQL_Latin1_General_CP1_CI_AS'

                    $currentState.Reasons | Should-BeCollection -Count 1
                    $currentState.Reasons[0].Code | Should-Be 'SqlDatabase:SqlDatabase:Collation'
                    $currentState.Reasons[0].Phrase | Should-Be 'The property Collation should be "Finnish_Swedish_CI_AS", but was "SQL_Latin1_General_CP1_CI_AS"'
                }
            }
        }
    }

    Context 'When the database is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource
        }

        It 'Should report <CurrentState>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockResource.Get()

                $result.Name | Should-Be 'TestDatabase'
                $result.Ensure | Should-Be $CurrentState
            }
        }
    }
}

Describe 'SqlDatabase\Set()' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                Name         = 'TestDatabase'
                InstanceName = 'NamedInstance'
            } |
                # Mock method GetCurrentState() which is called by the base method Get()
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                    return [System.Collections.Hashtable] @{
                        Name         = 'TestDatabase'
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
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance |
                    # Mock method Compare() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Compare' -Value {
                        return $null
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                        return
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 0
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance |
                    # Mock method Compare() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Compare' -Value {
                        return @{
                            Property      = 'Collation'
                            ExpectedValue = 'Finnish_Swedish_CI_AS'
                            ActualValue   = 'SQL_Latin1_General_CP1_CI_AS'
                        }
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                        return
                    }
            }
        }

        It 'Should call method Modify()' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 1
            }
        }
    }

    Context 'When the database is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource

            InModuleScope -ScriptBlock {
                $script:mockChanges = @()
                $script:mockResource | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                    $script:mockChanges += $args[0]
                }
            }
        }

        It 'Should call Modify only for a change in Ensure' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = $script:mockResource.Set()

                if ($CurrentState -eq $DesiredState)
                {
                    $script:mockChanges.Count | Should-Be 0
                }
                else
                {
                    $script:mockChanges.Count | Should-Be 1
                    $script:mockChanges[0].Ensure | Should-Be $DesiredState

                    if ($DesiredState -eq 'Absent')
                    {
                        $script:mockChanges[0].Count | Should-Be 1
                    }
                }
            }
        }
    }

    Context 'When the database collection is unavailable' -Tag 'Lifecycle' {
        BeforeDiscovery {
            $unavailableCollectionCases = @(
                @{ Failure = 'null collection' }
                @{ Failure = 'collection getter'; ExpectedCause = 'Collection getter failed' }
                @{ Failure = 'named indexer'; ExpectedCause = 'Named lookup failed' }
            )
        }

        It 'Should stop Set before Modify for <Failure>' -ForEach $unavailableCollectionCases {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockCollection = $mockServer.Databases
                $expectedLookupCalls = 0

                switch ($Failure)
                {
                    'null collection'
                    {
                        $mockServer.Databases = $null
                    }

                    'collection getter'
                    {
                        $mockServer.MockDatabasesException = [System.InvalidOperationException]::new($ExpectedCause)
                    }

                    'named indexer'
                    {
                        $mockCollection.MockNamedLookupException = [System.InvalidOperationException]::new($ExpectedCause)
                        $expectedLookupCalls = 1
                    }
                }

                $mockResource = [SqlDatabase] @{
                    Name          = 'TestDatabase'
                    InstanceName  = 'NamedInstance'
                    Ensure        = 'Present'
                    RecoveryModel = 'Simple'
                }

                $mockResource.SqlServerObject = $mockServer
                $script:mockModifyCalls = 0
                $mockResource | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                    $script:mockModifyCalls += 1
                }

                $expectedMessage = $mockResource.localizedData.EvaluatingDatabaseState -f 'TestDatabase', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failureRecord = { $mockResource.Set() } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                if ($Failure -ne 'null collection')
                {
                    $failureRecord.Exception.Message | Should-BeLikeString "*$ExpectedCause*"
                }

                $script:mockModifyCalls | Should-Be 0
                $mockCollection.NamedLookupCalls | Should-Be $expectedLookupCalls
            }
        }
    }
}

Describe 'SqlDatabase\Test()' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                Name         = 'TestDatabase'
                InstanceName = 'NamedInstance'
            } |
                # Mock method GetCurrentState() which is called by the base method Get()
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                    return [System.Collections.Hashtable] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        ServerName   = Get-ComputerName
                    }
                } -PassThru
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance |
                    # Mock method Compare() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Compare' -Value {
                        return $null
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                        return
                    }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance.Test() | Should-BeTrue
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance |
                    # Mock method Compare() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Compare' -Value {
                        <#
                            Compare() method shall only return the properties NOT in
                            desired state, in the format of the command Compare-DscParameterState.
                        #>
                        return @(
                            @{
                                Property      = 'Collation'
                                ExpectedValue = 'Finnish_Swedish_CI_AS'
                                ActualValue   = 'SQL_Latin1_General_CP1_CI_AS'
                            }
                        )
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                        return
                    }
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the database is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource
        }

        It 'Should compare the current state with <DesiredState>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockResource.Test()

                if ($CurrentState -eq $DesiredState)
                {
                    $result | Should-BeTrue
                }
                else
                {
                    $result | Should-BeFalse
                }
            }
        }
    }
}

Describe 'SqlDatabase\GetCurrentState()' -Tag 'GetCurrentState' {
    Context 'When the database lookup reports an access error' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Database read failed' -Category PermissionDenied
            }
        }

        It 'Should report the failure without returning a database state' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabase] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockProperties = @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $expectedMessage = $mockResource.localizedData.EvaluatingDatabaseState -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState($mockProperties) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*"
                $failure.Exception.Message | Should-BeLikeString '*Database read failed*'
            }
        }
    }

    Context 'When database is missing in the current state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name         = 'TestDatabase'
                    InstanceName = 'NamedInstance'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                    } -PassThru
            }
        }

        It 'Should return the correct values' {
            InModuleScope -ScriptBlock {
                $currentState = $script:mockSqlDatabaseInstance.GetCurrentState(
                    @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.InstanceName | Should-Be 'NamedInstance'
                $currentState.ServerName | Should-Be (Get-ComputerName)
                $currentState.Credential | Should-BeFalsy

                # Database doesn't exist, so Name should not be in current state
                $currentState.Keys | Should-NotContainCollection 'Name'
            }
        }

        Context 'When using property Credential' {
            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Credential = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )

                    $currentState = $script:mockSqlDatabaseInstance.GetCurrentState(
                        @{
                            Name         = 'TestDatabase'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.ServerName | Should-Be (Get-ComputerName)

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])
                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'
                }
            }
        }
    }

    Context 'When the database is present in the current state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name         = 'TestDatabase'
                    InstanceName = 'NamedInstance'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    } -PassThru
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                    'TestDatabase'
                )

                $mockDatabaseObject.Collation = 'SQL_Latin1_General_CP1_CI_AS'
                $mockDatabaseObject.CompatibilityLevel = [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version150
                $mockDatabaseObject.RecoveryModel = [Microsoft.SqlServer.Management.Smo.RecoveryModel]::Full
                $mockDatabaseObject.Owner = 'sa'
                $mockDatabaseObject.SnapshotIsolationState = [Microsoft.SqlServer.Management.Smo.SnapshotIsolationState]::Disabled
                $mockDatabaseObject.AutoClose = $false
                $mockDatabaseObject.AutoShrink = $false
                $mockDatabaseObject.ReadOnly = $false

                return $mockDatabaseObject
            }
        }

        It 'Should return the correct values' {
            InModuleScope -ScriptBlock {
                $currentState = $script:mockSqlDatabaseInstance.GetCurrentState(
                    @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.InstanceName | Should-Be 'NamedInstance'
                $currentState.ServerName | Should-Be (Get-ComputerName)
                $currentState.Credential | Should-BeFalsy
                $currentState.Name | Should-Be 'TestDatabase'
                $currentState.Collation | Should-Be 'SQL_Latin1_General_CP1_CI_AS'
                $currentState.CompatibilityLevel | Should-Be 'Version150'
                $currentState.RecoveryModel | Should-Be 'Full'
                $currentState.OwnerName | Should-Be 'sa'
                $currentState.SnapshotIsolation | Should-BeFalse
                $currentState.AutoClose | Should-BeFalse
                $currentState.AutoShrink | Should-BeFalse
                $currentState.ReadOnly | Should-BeFalse
            }
        }
    }
}

Describe 'SqlDatabase\Modify()' -Tag 'Modify' {
    Context 'When the newly created database cannot be read' {
        BeforeAll {
            Mock -CommandName New-SqlDscDatabase
            Mock -CommandName Enable-SqlDscDatabaseSnapshotIsolation
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should stop before enabling snapshot isolation' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabase] @{
                    Name              = 'Sales'
                    InstanceName      = 'MSSQLSERVER'
                    Ensure            = 'Present'
                    SnapshotIsolation = $true
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{ Ensure = 'Present' }) } |
                    Should-Throw -ExceptionMessage '*Lookup failed*'
            }

            Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                $Refresh
            }
            Should-NotInvoke -CommandName Enable-SqlDscDatabaseSnapshotIsolation
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Get-DscProperty'
                Changes    = @{ Ensure = 'Present' }
            }
            @{
                Dependency = 'Get-SqlDscDatabase'
                Changes    = @{
                    SnapshotIsolation = $true
                    RecoveryModel     = 'Simple'
                }
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            Mock -CommandName New-SqlDscDatabase
            Mock -CommandName Enable-SqlDscDatabaseSnapshotIsolation
            Mock -CommandName Set-SqlDscDatabaseProperty

            Mock -CommandName $Dependency -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Operation failed' -Category ReadError
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlDatabase] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = 'Present'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify($Changes) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }

            Should-NotInvoke -CommandName New-SqlDscDatabase
            Should-NotInvoke -CommandName Enable-SqlDscDatabaseSnapshotIsolation
            Should-NotInvoke -CommandName Set-SqlDscDatabaseProperty
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When database is present but should be absent' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        Ensure       = 'Absent'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Remove-SqlDscDatabase
            }

            It 'Should call the correct mock' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Ensure = 'Absent'
                        }
                    )

                    Should-Invoke -CommandName Remove-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When database is absent but should be present' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName New-SqlDscDatabase
            }

            It 'Should call the correct mock' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Ensure = 'Present'
                        }
                    )

                    Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }

            Context 'When the database should also have an owner' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                            Name         = 'TestDatabase'
                            InstanceName = 'NamedInstance'
                            OwnerName    = 'DOMAIN\User'
                        } |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                            }  -PassThru |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                                return
                            } -PassThru
                    }

                    Mock -CommandName New-SqlDscDatabase
                }

                It 'Should call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlDatabaseInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                Ensure    = 'Present'
                                OwnerName = 'DOMAIN\User'
                            }
                        )

                        # New-SqlDscDatabase handles OwnerName directly, so Get-SqlDscDatabase is not called.
                        Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Scope It -Times 1
                    }
                }
            }

            Context 'When the database should also have snapshot isolation enabled' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                            Name              = 'TestDatabase'
                            InstanceName      = 'NamedInstance'
                            SnapshotIsolation = $true
                        } |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                            }  -PassThru |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                                return
                            } -PassThru
                    }

                    Mock -CommandName New-SqlDscDatabase

                    Mock -CommandName Get-SqlDscDatabase -MockWith {
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                            (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                            'TestDatabase'
                        )
                    }

                    Mock -CommandName Enable-SqlDscDatabaseSnapshotIsolation
                }

                It 'Should call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlDatabaseInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                Ensure            = 'Present'
                                SnapshotIsolation = $true
                            }
                        )

                        Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Enable-SqlDscDatabaseSnapshotIsolation -Exactly -Scope It -Times 1
                    }
                }
            }
        }

        Context 'When property Collation is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        Collation    = 'Finnish_Swedish_CI_AS'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )
                }

                Mock -CommandName Set-SqlDscDatabaseProperty
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Collation = 'Finnish_Swedish_CI_AS'
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscDatabaseProperty -Exactly -ParameterFilter {
                        $Collation -eq 'Finnish_Swedish_CI_AS'
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When property RecoveryModel is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name          = 'TestDatabase'
                        InstanceName  = 'NamedInstance'
                        RecoveryModel = 'Simple'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )
                }

                Mock -CommandName Set-SqlDscDatabaseProperty
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            RecoveryModel = 'Simple'
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscDatabaseProperty -Exactly -ParameterFilter {
                        $RecoveryModel -eq [Microsoft.SqlServer.Management.Smo.RecoveryModel]::Simple
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When property OwnerName is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        OwnerName    = 'DOMAIN\NewOwner'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )

                    $mockDatabaseObject |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                            # SetOwner method will be called - we verify through Get-SqlDscDatabase being called
                        }

                    return $mockDatabaseObject
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            OwnerName = 'DOMAIN\NewOwner'
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When property SnapshotIsolation should be enabled' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name              = 'TestDatabase'
                        InstanceName      = 'NamedInstance'
                        SnapshotIsolation = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )
                }

                Mock -CommandName Enable-SqlDscDatabaseSnapshotIsolation
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            SnapshotIsolation = $true
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Enable-SqlDscDatabaseSnapshotIsolation -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When property SnapshotIsolation should be disabled' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name              = 'TestDatabase'
                        InstanceName      = 'NamedInstance'
                        SnapshotIsolation = $false
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )
                }

                Mock -CommandName Disable-SqlDscDatabaseSnapshotIsolation
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            SnapshotIsolation = $false
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Disable-SqlDscDatabaseSnapshotIsolation -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When property AutoClose is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                        Name         = 'TestDatabase'
                        InstanceName = 'NamedInstance'
                        AutoClose    = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'AssertProperties' -Value {
                            return
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                        (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                        'TestDatabase'
                    )
                }

                Mock -CommandName Set-SqlDscDatabaseProperty
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlDatabaseInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            AutoClose = $true
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscDatabaseProperty -Exactly -ParameterFilter {
                        $AutoClose -eq $true
                    } -Scope It -Times 1
                }
            }
        }
    }
}

Describe 'SqlDatabase\AssertProperties()' -Tag 'AssertProperties' {
    Context 'When the server cannot enumerate collations' {
        It 'Should preserve the enumeration error' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabase] @{ Name = 'Sales' }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockResource.SqlServerObject | Add-Member -MemberType ScriptMethod -Name EnumCollations -Force -Value {
                    throw 'Collations unavailable'
                }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.AssertProperties(@{ Collation = 'Latin1_General_CI_AS' }) } |
                    Should-Throw -ExceptionMessage '*Collations unavailable*'
            }
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Get-SqlDscDatabase'
                Changes    = @{
                    IsLedger           = $true
                    CompatibilityLevel = 150
                }
            }
            @{
                Dependency = 'Get-SqlDscCompatibilityLevel'
                Changes    = @{ CompatibilityLevel = 150 }
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            Mock -CommandName Get-SqlDscCompatibilityLevel

            Mock -CommandName $Dependency -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Operation failed' -Category PermissionDenied
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlDatabase] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.AssertProperties($Changes) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }

            if ($Dependency -eq 'Get-SqlDscDatabase')
            {
                Should-NotInvoke -CommandName Get-SqlDscCompatibilityLevel
            }
        }
    }

    Context 'When trying to change CatalogCollation on existing database' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name             = 'TestDatabase'
                    InstanceName     = 'NamedInstance'
                    CatalogCollation = 'SqlLatin1GeneralCp1CiAs'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    } -PassThru
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                    'TestDatabase'
                )

                $mockDatabaseObject.CatalogCollation = [Microsoft.SqlServer.Management.Smo.CatalogCollationType]::DatabaseDefault

                return $mockDatabaseObject
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $mockErrorMessage = Get-InvalidOperationRecord -Message (
                    $mockSqlDatabaseInstance.localizedData.CatalogCollationCannotBeChanged
                )

                $null = {
                    $script:mockSqlDatabaseInstance.AssertProperties(
                        @{
                            CatalogCollation = 'SqlLatin1GeneralCp1CiAs'
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When trying to change IsLedger on existing database' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name         = 'TestDatabase'
                    InstanceName = 'NamedInstance'
                    IsLedger     = $true
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    } -PassThru
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @(
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'),
                    'TestDatabase'
                )

                $mockDatabaseObject.IsLedger = $false

                return $mockDatabaseObject
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $mockErrorMessage = Get-InvalidOperationRecord -Message (
                    $mockSqlDatabaseInstance.localizedData.IsLedgerCannotBeChanged
                )

                $null = {
                    $script:mockSqlDatabaseInstance.AssertProperties(
                        @{
                            IsLedger = $true
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When specifying an invalid collation' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name         = 'TestDatabase'
                    InstanceName = 'NamedInstance'
                    Collation    = 'Invalid_Collation'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        $serverObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'

                        $serverObject |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                                return @(
                                    [PSCustomObject] @{ Name = 'SQL_Latin1_General_CP1_CI_AS' }
                                    [PSCustomObject] @{ Name = 'Finnish_Swedish_CI_AS' }
                                )
                            }

                        return $serverObject
                    } -PassThru
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $mockErrorMessage = Get-InvalidArgumentRecord -ArgumentName 'Collation' -Message (
                    $mockSqlDatabaseInstance.localizedData.InvalidCollation -f 'Invalid_Collation', 'NamedInstance'
                )

                $null = {
                    $script:mockSqlDatabaseInstance.AssertProperties(
                        @{
                            Collation = 'Invalid_Collation'
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When specifying an invalid compatibility level' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlDatabaseInstance = [SqlDatabase] @{
                    Name               = 'TestDatabase'
                    InstanceName       = 'NamedInstance'
                    CompatibilityLevel = 'Version80'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    } -PassThru
            }

            Mock -CommandName Get-SqlDscCompatibilityLevel -MockWith {
                return @(
                    [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version150
                    [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version140
                )
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $mockErrorMessage = Get-InvalidArgumentRecord -ArgumentName 'CompatibilityLevel' -Message (
                    $mockSqlDatabaseInstance.localizedData.InvalidCompatibilityLevel -f 'Version80', 'NamedInstance'
                )

                $null = {
                    $script:mockSqlDatabaseInstance.AssertProperties(
                        @{
                            CompatibilityLevel = 'Version80'
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }
}
