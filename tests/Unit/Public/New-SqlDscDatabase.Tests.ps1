[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscDatabase' -Tag 'Public' {
    Context 'When the server does not support catalog collation' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.VersionMajor = 14
        }

        It 'Should reject catalog collation before creating the database' {
            $null = { New-SqlDscDatabase -ServerObject $mockServer -Name 'Sales' -CatalogCollation DatabaseDefault -Force } |
                Should-Throw -FullyQualifiedErrorId 'NSD0005,New-SqlDscDatabase'
        }
    }

    Context 'When SMO cannot create the database' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName New-Object -MockWith {
                throw 'Cannot allocate data file'
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database'
            }
        }

        It 'Should report the database creation failure' {
            $null = { New-SqlDscDatabase -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -FullyQualifiedErrorId 'NSD0002,New-SqlDscDatabase'
        }
    }

    Context 'When the Databases collection cannot refresh' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                if ($ArgumentList[0] -eq $mockFirstServer)
                {
                    return $mockFirstObject
                }

                return $mockNewObject
            }
        }

        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockFirstObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockNewObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')

            foreach ($mockObject in @($mockFirstObject, $mockNewObject))
            {
                Add-Member -InputObject $mockObject -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockObject -MemberType ScriptMethod -Name Create -Force -Value {
                    $this.MockWrites++
                }
            }

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | New-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstObject
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockNewObject
            $mockFirstObject.MockWrites | Should-Be 1
            $mockNewObject.MockWrites | Should-Be 1
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' -and $ArgumentList[0] -eq $mockServer
            }
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' -and $ArgumentList[0] -eq $mockNextServer
            }
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | New-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstObject
            $mockFirstObject.MockWrites | Should-Be 1
            $mockNewObject.MockWrites | Should-Be 0
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' -and $ArgumentList[0] -eq $mockServer
            }
        }
    }

    Context 'When creating a new database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
            $mockServerObject | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                    @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                )
            } -Force

            Mock -CommandName 'New-Object' -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $ArgumentList[1] -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'IsLedger' -Value $false -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $false -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'AutoShrink' -Value $false -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'PageVerify' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'ReadOnly' -Value $false -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'MaxDop' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'TargetRecoveryTime' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'ContainmentType' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DelayedDurability' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    # Mock implementation
                } -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetOwner' -Value {
                    param($OwnerName)
                    # Mock implementation
                } -Force
                return $mockDatabaseObject
            }
        }

        It 'Should create a database successfully with minimal parameters' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
            Should-Invoke -CommandName 'New-Object' -Exactly -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -Times 1
        }

        It 'Should create a database with specified properties' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase2' -Collation 'SQL_Latin1_General_CP1_CI_AS' -RecoveryModel 'Simple' -CompatibilityLevel 'Version150' -OwnerName 'sa' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase2'
            $result.RecoveryModel | Should-Be 'Simple'
            $result.Collation | Should-Be 'SQL_Latin1_General_CP1_CI_AS'
            $result.CompatibilityLevel | Should-Be 'Version150'
        }

        BeforeDiscovery {
            $mockCatalogCollationCases = @(
                @{
                    MockCatalogCollation         = 'Database Default'
                    MockExpectedCatalogCollation = 'DatabaseDefault'
                }
                @{
                    MockCatalogCollation         = 'Latin1_General_100_CI_AS_KS_WS_SC'
                    MockExpectedCatalogCollation = 'ContainedDatabaseFixedCollation'
                }
                @{
                    MockCatalogCollation         = 'SQL_Latin1_General_CP1_CI_AS'
                    MockExpectedCatalogCollation = 'SQLLatin1GeneralCP1CIAS'
                }
                @{
                    MockCatalogCollation         = 2
                    MockExpectedCatalogCollation = 'SQLLatin1GeneralCP1CIAS'
                }
                @{
                    MockCatalogCollation         = [Microsoft.SqlServer.Management.Smo.CatalogCollationType]::SQLLatin1GeneralCP1CIAS
                    MockExpectedCatalogCollation = 'SQLLatin1GeneralCP1CIAS'
                }
            )
        }

        It 'Should apply catalog collation <MockCatalogCollation>' -ForEach $mockCatalogCollationCases {
            $mockParameters = @{
                ServerObject     = $mockServerObject
                Name             = 'Sales'
                CatalogCollation = $MockCatalogCollation
                Force            = $true
            }

            $mockResult = New-SqlDscDatabase @mockParameters

            $mockResult.CatalogCollation.ToString() | Should-Be $MockExpectedCatalogCollation
        }

        It 'Should create a ledger database with IsLedger set to true' {
            # Create a mock server for SQL Server 2022 (version 16) which supports IsLedger
            $mockServerObject2022 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject2022 | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance2022' -Force
            $mockServerObject2022 | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 16 -Force
            $mockServerObject2022 | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            $result = New-SqlDscDatabase -ServerObject $mockServerObject2022 -Name 'LedgerDatabase' -IsLedger -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'LedgerDatabase'
            $result.IsLedger | Should-BeTrue
        }

        It 'Should create a ledger database on SQL Server 2025 (version 17) with IsLedger set to true' {
            # Create a mock server for SQL Server 2025 (version 17) which should also support IsLedger
            $mockServerObject2025 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject2025 | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance2025' -Force
            $mockServerObject2025 | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 17 -Force
            $mockServerObject2025 | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            $result = New-SqlDscDatabase -ServerObject $mockServerObject2025 -Name 'LedgerDatabase2025' -IsLedger -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'LedgerDatabase2025'
            $result.IsLedger | Should-BeTrue
        }

        It 'Should accept CompatibilityLevel Version170 on SQL Server 2025' {
            # Mock a SQL Server 2025 server object
            $mockServerObject2025 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject2025 | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance2025' -Force
            $mockServerObject2025 | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 17 -Force
            $mockServerObject2025 | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            $result = New-SqlDscDatabase -ServerObject $mockServerObject2025 -Name 'TestDatabase170' -CompatibilityLevel 'Version170' -Force

            $result | Should-BeTruthy
            $result.CompatibilityLevel | Should-Be 'Version170'
        }

        It 'Should create a database with additional boolean properties set' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabaseWithProps' -AutoClose -AutoShrink -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabaseWithProps'
            $result.AutoClose | Should-BeTrue
            $result.AutoShrink | Should-BeTrue
        }

        It 'Should create a database with integer properties set' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabaseWithIntProps' -MaxDop 4 -TargetRecoveryTime 60 -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabaseWithIntProps'
            $result.MaxDop | Should-Be 4
            $result.TargetRecoveryTime | Should-Be 60
        }

        It 'Should create a database with enum properties set' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabaseWithEnumProps' -ContainmentType 'Partial' -PageVerify 'Checksum' -DelayedDurability 'Allowed' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabaseWithEnumProps'
            $result.ContainmentType | Should-Be 'Partial'
            $result.PageVerify | Should-Be 'Checksum'
            $result.DelayedDurability | Should-Be 'Allowed'
        }

        It 'Should throw error when database already exists' {
            $mockServerObjectWithExistingDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectWithExistingDb | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectWithExistingDb | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'ExistingDatabase' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                }
            } -Force

            $null = { New-SqlDscDatabase -ServerObject $mockServerObjectWithExistingDb -Name 'ExistingDatabase' -Force } |
                Should-Throw -ExceptionMessage '*already exists*'
        }
    }

    Context 'When testing parameter validation errors' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{}
            } -Force
            $mockServerObject | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                    @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                )
            } -Force
        }

        It 'Should throw error when CompatibilityLevel is invalid for SQL Server version' {
            $errorRecord = { New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDB' -CompatibilityLevel 'Version80' -Force } |
                Should-Throw -ExceptionMessage '*not a valid compatibility level*'

            $errorRecord.Exception.Message | Should-BeLikeString '*not a valid compatibility level*'
            $errorRecord.FullyQualifiedErrorId | Should-Be 'NSD0003,New-SqlDscDatabase'
            $errorRecord.CategoryInfo.Category | Should-Be 'InvalidArgument'
            $errorRecord.CategoryInfo.TargetName | Should-Be 'Version80'
        }

        It 'Should throw error when Collation is invalid' {
            $errorRecord = { New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDB' -Collation 'InvalidCollation' -Force } |
                Should-Throw -ExceptionMessage '*not a valid collation*'

            $errorRecord.Exception.Message | Should-BeLikeString '*not a valid collation*'
            $errorRecord.FullyQualifiedErrorId | Should-Be 'NSD0004,New-SqlDscDatabase'
            $errorRecord.CategoryInfo.Category | Should-Be 'InvalidArgument'
            $errorRecord.CategoryInfo.TargetName | Should-Be 'InvalidCollation'
        }

        It 'Should throw error when IsLedger is used on SQL Server version older than 2022' {
            $errorRecord = { New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDB' -IsLedger -Force } |
                Should-Throw -ExceptionMessage '*IsLedger is not supported*'

            $errorRecord.Exception.Message | Should-BeLikeString '*IsLedger is not supported*'
            $errorRecord.FullyQualifiedErrorId | Should-Be 'NSD0007,New-SqlDscDatabase'
            $errorRecord.CategoryInfo.Category | Should-Be 'InvalidOperation'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'New-SqlDscDatabase').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscDatabase'
                MockParameterSetName   = 'Database'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Collation <string>] [-CatalogCollation <string>] [-CompatibilityLevel <string>] [-RecoveryModel <string>] [-OwnerName <string>] [-IsLedger] [-AcceleratedRecoveryEnabled] [-AnsiNullDefault] [-AnsiNullsEnabled] [-AnsiPaddingEnabled] [-AnsiWarningsEnabled] [-ArithmeticAbortEnabled] [-AutoClose] [-AutoCreateIncrementalStatisticsEnabled] [-AutoCreateStatisticsEnabled] [-AutoShrink] [-AutoUpdateStatisticsAsync] [-AutoUpdateStatisticsEnabled] [-BrokerEnabled] [-ChangeTrackingAutoCleanUp] [-ChangeTrackingEnabled] [-CloseCursorsOnCommitEnabled] [-ConcatenateNullYieldsNull] [-DatabaseOwnershipChaining] [-DataRetentionEnabled] [-DateCorrelationOptimization] [-EncryptionEnabled] [-HonorBrokerPriority] [-IsFullTextEnabled] [-IsParameterizationForced] [-IsReadCommittedSnapshotOn] [-IsSqlDw] [-IsVarDecimalStorageFormatEnabled] [-LegacyCardinalityEstimation <DatabaseScopedConfigurationOnOff>] [-LegacyCardinalityEstimationForSecondary <DatabaseScopedConfigurationOnOff>] [-LocalCursorsDefault] [-NestedTriggersEnabled] [-NumericRoundAbortEnabled] [-ParameterSniffing <DatabaseScopedConfigurationOnOff>] [-ParameterSniffingForSecondary <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixes <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixesForSecondary <DatabaseScopedConfigurationOnOff>] [-QuotedIdentifiersEnabled] [-ReadOnly] [-RecursiveTriggersEnabled] [-RemoteDataArchiveEnabled] [-RemoteDataArchiveUseFederatedServiceAccount] [-TemporalHistoryRetentionEnabled] [-TransformNoiseWords] [-Trustworthy] [-ChangeTrackingRetentionPeriod <int>] [-DefaultFullTextLanguage <int>] [-DefaultLanguage <int>] [-MaxDop <int>] [-MaxDopForSecondary <int>] [-MirroringRedoQueueMaxSize <int>] [-MirroringTimeout <int>] [-TargetRecoveryTime <int>] [-TwoDigitYearCutoff <int>] [-MaxSizeInBytes <double>] [-FilestreamDirectoryName <string>] [-MirroringPartner <string>] [-MirroringPartnerInstance <string>] [-MirroringWitness <string>] [-PersistentVersionStoreFileGroup <string>] [-PrimaryFilePath <string>] [-RemoteDataArchiveCredential <string>] [-RemoteDataArchiveEndpoint <string>] [-RemoteDataArchiveLinkedServer <string>] [-RemoteDatabaseName <string>] [-ChangeTrackingRetentionPeriodUnits <RetentionPeriodUnits>] [-ContainmentType <ContainmentType>] [-DelayedDurability <DelayedDurability>] [-FilestreamNonTransactedAccess <FilestreamNonTransactedAccessType>] [-MirroringSafetyLevel <MirroringSafetyLevel>] [-PageVerify <PageVerify>] [-UserAccess <DatabaseUserAccess>] [-FileGroup <DatabaseFileGroupSpec[]>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscDatabase'
                MockParameterSetName   = 'Snapshot'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -DatabaseSnapshotBaseName <string> [-FileGroup <DatabaseFileGroupSpec[]>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use Database as the default parameter set' {
            (Get-Command -Name 'New-SqlDscDatabase').DefaultParameterSet | Should-Be 'Database'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'New-SqlDscDatabase'
                MockParameterSetName           = 'Database'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'New-SqlDscDatabase'
                MockParameterSetName           = 'Snapshot'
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscDatabase').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'New-SqlDscDatabase'
                MockParameterName  = 'CatalogCollation'
                MockExpectedValues = @(
                    'DatabaseDefault', 'ContainedDatabaseFixedCollation', 'SQLLatin1GeneralCP1CIAS',
                    'Database Default', 'Latin1_General_100_CI_AS_KS_WS_SC', 'SQL_Latin1_General_CP1_CI_AS',
                    '0', '1', '2'
                )
            }
            @{
                MockCommandName    = 'New-SqlDscDatabase'
                MockParameterName  = 'CompatibilityLevel'
                MockExpectedValues = @(
                    'Version80'
                    'Version90'
                    'Version100'
                    'Version110'
                    'Version120'
                    'Version130'
                    'Version140'
                    'Version150'
                    'Version160'
                    'Version170'
                )
            }
            @{
                MockCommandName    = 'New-SqlDscDatabase'
                MockParameterName  = 'RecoveryModel'
                MockExpectedValues = @('Simple', 'Full', 'BulkLogged')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscDatabase').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When creating a database snapshot' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force

            # Mock source database
            $mockSourceDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockSourceDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'SourceDatabase' -Force

            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'SourceDatabase' = $mockSourceDatabase
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            Mock -CommandName 'New-Object' -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $ArgumentList[1] -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DatabaseSnapshotBaseName' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    # Mock implementation
                } -Force
                return $mockDatabaseObject
            }
        }

        It 'Should create a database snapshot successfully' {
            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseSnapshotBaseName 'SourceDatabase' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            $result.DatabaseSnapshotBaseName | Should-Be 'SourceDatabase'
            Should-Invoke -CommandName 'New-Object' -Exactly -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -Times 1
        }

        It 'Should throw error when source database does not exist' {
            $mockServerObjectNoSourceDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectNoSourceDb | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectNoSourceDb | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{}
            } -Force

            $null = { New-SqlDscDatabase -ServerObject $mockServerObjectNoSourceDb -Name 'TestSnapshot' -DatabaseSnapshotBaseName 'NonExistentDatabase' -Force } |
                Should-Throw -ExceptionMessage '*does not exist*'
        }
    }

    Context 'When creating a database snapshot with FileGroup' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force

            # Mock source database
            $mockSourceDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockSourceDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'SourceDatabase' -Force

            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'SourceDatabase' = $mockSourceDatabase
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            Mock -CommandName 'New-Object' -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject.Name = $ArgumentList[1]
                $mockDatabaseObject.DatabaseSnapshotBaseName = $null

                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    # Mock implementation
                } -Force
                return $mockDatabaseObject
            }

            # Mock the helper commands used by New-SqlDscDatabase
            Mock -CommandName 'New-SqlDscFileGroup' -ParameterFilter { $null -ne $FileGroupSpec } -MockWith {
                $mockFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
                $mockFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $FileGroupSpec.Name -Force
                return $mockFileGroup
            }

            Mock -CommandName 'Add-SqlDscFileGroup'

            # Mock helper commands used in tests
            Mock -CommandName 'New-SqlDscDataFile' -MockWith {
                return [DatabaseFileSpec]@{
                    Name = $Name
                    FileName = $FileName
                }
            }

            Mock -CommandName 'New-SqlDscFileGroup' -ParameterFilter { $null -eq $FileGroupSpec } -MockWith {
                return [DatabaseFileGroupSpec]@{
                    Name = $Name
                    Files = $Files
                }
            }
        }

        It 'Should create a database snapshot with FileGroup spec successfully' {
            # Create file spec using New-SqlDscDataFile with -AsSpec
            $fileSpec = New-SqlDscDataFile -Name 'TestSnapshot_Data' -FileName 'C:\Snapshots\TestSnapshot_Data.ss' -AsSpec

            # Create filegroup spec using New-SqlDscFileGroup with -AsSpec
            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($fileSpec) -AsSpec

            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseSnapshotBaseName 'SourceDatabase' -FileGroup @($fileGroupSpec) -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            $result.DatabaseSnapshotBaseName | Should-Be 'SourceDatabase'
            Should-Invoke -CommandName 'New-SqlDscFileGroup' -Exactly -Scope It -Times 1
            Should-Invoke -CommandName 'Add-SqlDscFileGroup' -Exactly -Scope It -Times 1
        }
    }

    BeforeDiscovery {
        $fileGroupFailureCases = @(
            @{
                Failure          = 'conversion'
                ExpectedMessage  = 'File group conversion failed'
                ExpectedAddCalls = 1
            }
            @{
                Failure          = 'addition'
                ExpectedMessage  = 'File group addition failed'
                ExpectedAddCalls = 2
            }
        )
    }

    Context 'When the <Failure> of a required file group fails' -ForEach $fileGroupFailureCases {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $fileGroupSpecs = @(
                (New-SqlDscFileGroup -Name 'PRIMARY' -AsSpec)
                (New-SqlDscFileGroup -Name 'FailedGroup' -AsSpec)
                (New-SqlDscFileGroup -Name 'NextGroup' -AsSpec)
            )

            Add-Member -InputObject $mockDatabase -NotePropertyName CreateCalls -NotePropertyValue 0
            Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name Create -Force -Value {
                $this.CreateCalls++
            }
            Add-Member -InputObject $mockDatabase -NotePropertyName SetOwnerCalls -NotePropertyValue 0
            Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetOwner -Force -Value {
                $this.SetOwnerCalls++
            }
            Add-Member -InputObject $mockDatabase.FileGroups -NotePropertyName AddCalls -NotePropertyValue 0
            Add-Member -InputObject $mockDatabase.FileGroups -MemberType ScriptMethod -Name Add -Force -Value {
                param ($fileGroup)

                $this.AddCalls++

                if ($fileGroup.Name -eq 'FailedGroup')
                {
                    throw [System.InvalidOperationException]::new('File group addition failed')
                }

                $this.Insert($this.Count, $fileGroup)
            }

            Mock -CommandName New-Object -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                return $mockDatabase
            }

            Mock -CommandName New-SqlDscFileGroup -MockWith {
                if ($Failure -eq 'conversion' -and $FileGroupSpec.Name -eq 'FailedGroup')
                {
                    throw [System.InvalidOperationException]::new('File group conversion failed')
                }

                return [Microsoft.SqlServer.Management.Smo.FileGroup]::new($Database, $FileGroupSpec.Name)
            }
        }

        It 'Should report the file group failure before creating a database' {
            $parameters = @{
                ServerObject = $mockServer
                Name         = 'Sales'
                FileGroup    = $fileGroupSpecs
                OwnerName    = 'SalesOwner'
                Force        = $true
                ErrorAction  = 'Stop'
            }
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                New-SqlDscDatabase @parameters |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.FullyQualifiedErrorId | Should-Be 'NSD0002,New-SqlDscDatabase'
            $mockError.Exception.GetBaseException().Message | Should-Be $ExpectedMessage
            $mockResult.Count | Should-Be 0
            $mockDatabase.FileGroups.AddCalls | Should-Be $ExpectedAddCalls
            $mockDatabase.FileGroups.Count | Should-Be 1
            $mockDatabase.FileGroups[0].Name | Should-Be 'PRIMARY'
            $mockDatabase.CreateCalls | Should-Be 0
            $mockDatabase.SetOwnerCalls | Should-Be 0
            Should-Invoke -CommandName New-SqlDscFileGroup -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName New-SqlDscFileGroup -ParameterFilter {
                $FileGroupSpec.Name -eq 'NextGroup'
            }
        }
    }

    Context 'When creating a database with custom file groups using spec objects' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            Mock -CommandName 'New-Object' -ParameterFilter { $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' } -MockWith {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $ArgumentList[1] -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value $null -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    # Mock implementation
                } -Force
                return $mockDatabaseObject
            }

            Mock -CommandName 'New-SqlDscFileGroup' -ParameterFilter { $null -ne $FileGroupSpec } -MockWith {
                $mockFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
                $mockFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $FileGroupSpec.Name -Force
                return $mockFileGroup
            }

            Mock -CommandName 'Add-SqlDscFileGroup'

            # Mock helper commands used in tests
            Mock -CommandName 'New-SqlDscDataFile' -MockWith {
                return [DatabaseFileSpec]@{
                    Name = $Name
                    FileName = $FileName
                    Size = $Size
                    Growth = $Growth
                    GrowthType = $GrowthType
                    IsPrimaryFile = $IsPrimaryFile.IsPresent
                }
            }

            Mock -CommandName 'New-SqlDscFileGroup' -ParameterFilter { $null -eq $FileGroupSpec } -MockWith {
                return [DatabaseFileGroupSpec]@{
                    Name = $Name
                    Files = $Files
                    IsDefault = $IsDefault.IsPresent
                }
            }
        }

        It 'Should create a database with custom PRIMARY filegroup using -AsSpec parameters' {
            # Create file spec with parameters using -AsSpec
            $primaryFile = New-SqlDscDataFile -Name 'TestDB_Primary' -FileName 'D:\SQLData\TestDB.mdf' -Size 102400 -Growth 10240 -GrowthType 'KB' -IsPrimaryFile -AsSpec

            # Create filegroup spec with parameters using -AsSpec
            $primaryFileGroup = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($primaryFile) -IsDefault -AsSpec

            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDB' -FileGroup @($primaryFileGroup) -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDB'
            Should-Invoke -CommandName 'New-SqlDscFileGroup' -Exactly -Scope It -Times 1
            Should-Invoke -CommandName 'Add-SqlDscFileGroup' -Exactly -Scope It -Times 1
        }

        It 'Should create a database with multiple filegroups using -AsSpec parameters' {
            # Create PRIMARY filegroup
            $primaryFile = New-SqlDscDataFile -Name 'TestDB_Primary' -FileName 'D:\SQLData\TestDB.mdf' -Size 102400 -IsPrimaryFile -AsSpec
            $primaryFileGroup = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($primaryFile) -IsDefault -AsSpec

            # Create secondary filegroup
            $secondaryFile = New-SqlDscDataFile -Name 'TestDB_Secondary' -FileName 'E:\SQLData\TestDB.ndf' -Size 204800 -AsSpec
            $secondaryFileGroup = New-SqlDscFileGroup -Name 'SECONDARY' -Files @($secondaryFile) -AsSpec

            $result = New-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDB' -FileGroup @($primaryFileGroup, $secondaryFileGroup) -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDB'
            Should-Invoke -CommandName 'New-SqlDscFileGroup' -Exactly -Scope It -Times 2
            Should-Invoke -CommandName 'Add-SqlDscFileGroup' -Exactly -Scope It -Times 2
        }
    }
}
