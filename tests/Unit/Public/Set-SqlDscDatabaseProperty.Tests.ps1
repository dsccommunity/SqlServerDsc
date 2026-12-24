[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabaseProperty' -Tag 'Public' {
    Context 'When the compatibility level lookup fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockDatabase
            }
            Mock -CommandName Get-SqlDscCompatibilityLevel -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -CompatibilityLevel 'Version150' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
        }
    }

    Context 'When enumerating collations fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockDatabase
            }
            $mockServer | Add-Member -MemberType ScriptMethod -Name EnumCollations -Force -Value {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -Collation 'Latin1_General_CI_AS' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
        }
    }

    Context 'When removing common parameters fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockDatabase
            }
            Mock -CommandName Remove-CommonParameter -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -AutoClose -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
        }
    }

    Context 'When modifying a database using ServerObject and Name' {
        BeforeAll {
            $script:mockAlterCalled = $false

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version150' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $false -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'AutoShrink' -Value $false -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'PageVerify' -Value 'Checksum' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
                $mockParent | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                    return @(
                        @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                        @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                    )
                } -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:mockAlterCalled = $true
            } -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseObject
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
            $mockServerObject | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                    @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                )
            } -Force
        }

        It 'Should modify database properties successfully' {
            $script:mockAlterCalled = $false
            $mockDatabaseObject.RecoveryModel = 'Full' # Reset to initial value

            $null = Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -RecoveryModel 'Simple' -Force

            $mockDatabaseObject.RecoveryModel | Should-Be 'Simple'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }

        It 'Should modify multiple properties at once' {
            $script:mockAlterCalled = $false
            $mockDatabaseObject.AutoClose = $false # Reset to initial value
            $mockDatabaseObject.AutoShrink = $false # Reset to initial value
            $mockDatabaseObject.PageVerify = 'Checksum' # Reset to initial value

            $null = Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -AutoClose -AutoShrink -PageVerify 'None' -Force

            $mockDatabaseObject.AutoClose | Should-BeTrue
            $mockDatabaseObject.AutoShrink | Should-BeTrue
            $mockDatabaseObject.PageVerify | Should-Be 'None'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }

        It 'Should return database object when PassThru is specified' {
            $script:mockAlterCalled = $false
            $mockDatabaseObject.RecoveryModel = 'Full' # Reset to initial value

            $result = Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -RecoveryModel 'Simple' -Force -PassThru

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestDatabase'
            $mockDatabaseObject.RecoveryModel | Should-Be 'Simple'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }

        It 'Should stop before altering a missing database' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }
            $script:mockAlterCalled = $false

            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'NonExistentDatabase' -RecoveryModel 'Simple' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage ($expectedMessage -f 'NonExistentDatabase') -FullyQualifiedErrorId 'GSDD0001,Set-SqlDscDatabaseProperty'

            $script:mockAlterCalled | Should-BeFalse -Because 'Alter() should not have been called when database does not exist'
        }
    }

    Context 'When modifying a database using DatabaseObject' {
        BeforeAll {
            $script:mockAlterCalled = $false

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version150' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
                $mockParent | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                    return @(
                        @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                        @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                    )
                } -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:mockAlterCalled = $true
            } -Force
        }

        It 'Should modify database using database object' {
            $script:mockAlterCalled = $false

            $null = Set-SqlDscDatabaseProperty -DatabaseObject $mockDatabaseObject -RecoveryModel 'Simple' -Force

            $mockDatabaseObject.RecoveryModel | Should-Be 'Simple'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }
    }

    Context 'When testing CompatibilityLevel parameter validation' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                return @{
                    'TestDatabase' = $mockDatabaseObject
                }
            } -Force
            $mockServerObject | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' }
                )
            } -Force
        }

        It 'Should throw error when CompatibilityLevel is invalid for SQL Server version' {
            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -CompatibilityLevel 'Version80' -Force } |
                Should-Throw -ExceptionMessage '*not a valid compatibility level*' -FullyQualifiedErrorId 'SSDD0002,Set-SqlDscDatabaseProperty'
        }

        It 'Should allow valid CompatibilityLevel for SQL Server version' {
            $script:mockAlterCalled = $false

            $mockServerObjectWithValidDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectWithValidDb | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockDatabaseObjectWithValidProps = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version140' -Force
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:mockAlterCalled = $true
            } -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseObjectWithValidProps
                }
            } -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' }
                )
            } -Force

            $null = Set-SqlDscDatabaseProperty -ServerObject $mockServerObjectWithValidDb -Name 'TestDatabase' -CompatibilityLevel 'Version150' -Force

            $mockDatabaseObjectWithValidProps.CompatibilityLevel | Should-Be 'Version150'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }
    }

    Context 'When testing Collation parameter validation' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    # Mock implementation
                } -Force
                return @{
                    'TestDatabase' = $mockDatabaseObject
                }
            } -Force
            $mockServerObject | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                    @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                )
            } -Force
        }

        It 'Should throw error when Collation is invalid' {
            $null = { Set-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Collation 'InvalidCollation' -Force } |
                Should-Throw -ExceptionMessage '*not a valid collation*' -FullyQualifiedErrorId 'SSDD0003,Set-SqlDscDatabaseProperty'
        }

        It 'Should allow valid Collation' {
            $script:mockAlterCalled = $false

            $mockServerObjectWithValidDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectWithValidDb | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
            $mockDatabaseObjectWithValidProps = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockDatabaseObjectWithValidProps | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:mockAlterCalled = $true
            } -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                $databaseCollection = @{
                    'TestDatabase' = $mockDatabaseObjectWithValidProps
                }
                return $databaseCollection | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
            $mockServerObjectWithValidDb | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                return @(
                    @{ Name = 'SQL_Latin1_General_CP1_CI_AS' },
                    @{ Name = 'SQL_Latin1_General_Pref_CP850_CI_AS' }
                )
            } -Force

            $null = Set-SqlDscDatabaseProperty -ServerObject $mockServerObjectWithValidDb -Refresh -Name 'TestDatabase' -Collation 'SQL_Latin1_General_Pref_CP850_CI_AS' -Force

            $mockDatabaseObjectWithValidProps.Collation | Should-Be 'SQL_Latin1_General_Pref_CP850_CI_AS'
            $script:mockAlterCalled | Should-BeTrue -Because 'Alter() should have been called'
        }
    }

    Context 'When property is already set to desired value' {
        BeforeAll {
            $script:mockAlterCalled = $false

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Simple' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $true -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
                $mockParent | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                    return @(
                        @{ Name = 'SQL_Latin1_General_CP1_CI_AS' }
                    )
                } -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $script:mockAlterCalled = $true
            } -Force
        }

        It 'Should not call Alter() when property is already set to desired value' {
            $script:mockAlterCalled = $false

            $null = Set-SqlDscDatabaseProperty -DatabaseObject $mockDatabaseObject -RecoveryModel 'Simple' -Force

            $script:mockAlterCalled | Should-BeFalse -Because 'Alter() should not be called when property is already set'
        }

        It 'Should not call Alter() when all properties are already set' {
            $script:mockAlterCalled = $false

            $null = Set-SqlDscDatabaseProperty -DatabaseObject $mockDatabaseObject -RecoveryModel 'Simple' -AutoClose -Force

            $script:mockAlterCalled | Should-BeFalse -Because 'Alter() should not be called when all properties are already set'
        }
    }

    Context 'When database modification fails' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force
                $mockParent | Add-Member -MemberType 'ScriptMethod' -Name 'EnumCollations' -Value {
                    return @(
                        @{ Name = 'SQL_Latin1_General_CP1_CI_AS' }
                    )
                } -Force
                return $mockParent
            } -Force
            $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                throw 'Simulated Alter() failure'
            } -Force
        }

        It 'Should throw terminating error when Alter() fails' {
            $null = { Set-SqlDscDatabaseProperty -DatabaseObject $mockDatabaseObject -RecoveryModel 'Simple' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Failed to set properties*' -FullyQualifiedErrorId 'SSDD0004,Set-SqlDscDatabaseProperty'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscDatabaseProperty').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscDatabaseProperty'
                MockParameterSetName   = 'ServerObjectSet'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [-AcceleratedRecoveryEnabled] [-AnsiNullDefault] [-AnsiNullsEnabled] [-AnsiPaddingEnabled] [-AnsiWarningsEnabled] [-ArithmeticAbortEnabled] [-AutoClose] [-AutoCreateIncrementalStatisticsEnabled] [-AutoCreateStatisticsEnabled] [-AutoShrink] [-AutoUpdateStatisticsAsync] [-AutoUpdateStatisticsEnabled] [-BrokerEnabled] [-ChangeTrackingAutoCleanUp] [-ChangeTrackingEnabled] [-CloseCursorsOnCommitEnabled] [-ConcatenateNullYieldsNull] [-DatabaseOwnershipChaining] [-DataRetentionEnabled] [-DateCorrelationOptimization] [-EncryptionEnabled] [-HonorBrokerPriority] [-IsFullTextEnabled] [-IsParameterizationForced] [-IsReadCommittedSnapshotOn] [-IsSqlDw] [-IsVarDecimalStorageFormatEnabled] [-LegacyCardinalityEstimation <DatabaseScopedConfigurationOnOff>] [-LegacyCardinalityEstimationForSecondary <DatabaseScopedConfigurationOnOff>] [-LocalCursorsDefault] [-NestedTriggersEnabled] [-NumericRoundAbortEnabled] [-ParameterSniffing <DatabaseScopedConfigurationOnOff>] [-ParameterSniffingForSecondary <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixes <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixesForSecondary <DatabaseScopedConfigurationOnOff>] [-QuotedIdentifiersEnabled] [-ReadOnly] [-RecursiveTriggersEnabled] [-RemoteDataArchiveEnabled] [-RemoteDataArchiveUseFederatedServiceAccount] [-TemporalHistoryRetentionEnabled] [-TransformNoiseWords] [-Trustworthy] [-ChangeTrackingRetentionPeriod <int>] [-DefaultFullTextLanguage <int>] [-DefaultLanguage <int>] [-MaxDop <int>] [-MaxDopForSecondary <int>] [-MirroringRedoQueueMaxSize <int>] [-MirroringTimeout <int>] [-TargetRecoveryTime <int>] [-TwoDigitYearCutoff <int>] [-MaxSizeInBytes <double>] [-Collation <string>] [-FilestreamDirectoryName <string>] [-MirroringPartner <string>] [-MirroringPartnerInstance <string>] [-MirroringWitness <string>] [-PersistentVersionStoreFileGroup <string>] [-PrimaryFilePath <string>] [-RemoteDataArchiveCredential <string>] [-RemoteDataArchiveEndpoint <string>] [-RemoteDataArchiveLinkedServer <string>] [-RemoteDatabaseName <string>] [-ChangeTrackingRetentionPeriodUnits <RetentionPeriodUnits>] [-CompatibilityLevel <CompatibilityLevel>] [-ContainmentType <ContainmentType>] [-DelayedDurability <DelayedDurability>] [-FilestreamNonTransactedAccess <FilestreamNonTransactedAccessType>] [-MirroringSafetyLevel <MirroringSafetyLevel>] [-PageVerify <PageVerify>] [-RecoveryModel <RecoveryModel>] [-UserAccess <DatabaseUserAccess>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseProperty'
                MockParameterSetName   = 'DatabaseObjectSet'
                MockExpectedParameters = '-DatabaseObject <Database> [-AcceleratedRecoveryEnabled] [-AnsiNullDefault] [-AnsiNullsEnabled] [-AnsiPaddingEnabled] [-AnsiWarningsEnabled] [-ArithmeticAbortEnabled] [-AutoClose] [-AutoCreateIncrementalStatisticsEnabled] [-AutoCreateStatisticsEnabled] [-AutoShrink] [-AutoUpdateStatisticsAsync] [-AutoUpdateStatisticsEnabled] [-BrokerEnabled] [-ChangeTrackingAutoCleanUp] [-ChangeTrackingEnabled] [-CloseCursorsOnCommitEnabled] [-ConcatenateNullYieldsNull] [-DatabaseOwnershipChaining] [-DataRetentionEnabled] [-DateCorrelationOptimization] [-EncryptionEnabled] [-HonorBrokerPriority] [-IsFullTextEnabled] [-IsParameterizationForced] [-IsReadCommittedSnapshotOn] [-IsSqlDw] [-IsVarDecimalStorageFormatEnabled] [-LegacyCardinalityEstimation <DatabaseScopedConfigurationOnOff>] [-LegacyCardinalityEstimationForSecondary <DatabaseScopedConfigurationOnOff>] [-LocalCursorsDefault] [-NestedTriggersEnabled] [-NumericRoundAbortEnabled] [-ParameterSniffing <DatabaseScopedConfigurationOnOff>] [-ParameterSniffingForSecondary <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixes <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixesForSecondary <DatabaseScopedConfigurationOnOff>] [-QuotedIdentifiersEnabled] [-ReadOnly] [-RecursiveTriggersEnabled] [-RemoteDataArchiveEnabled] [-RemoteDataArchiveUseFederatedServiceAccount] [-TemporalHistoryRetentionEnabled] [-TransformNoiseWords] [-Trustworthy] [-ChangeTrackingRetentionPeriod <int>] [-DefaultFullTextLanguage <int>] [-DefaultLanguage <int>] [-MaxDop <int>] [-MaxDopForSecondary <int>] [-MirroringRedoQueueMaxSize <int>] [-MirroringTimeout <int>] [-TargetRecoveryTime <int>] [-TwoDigitYearCutoff <int>] [-MaxSizeInBytes <double>] [-Collation <string>] [-FilestreamDirectoryName <string>] [-MirroringPartner <string>] [-MirroringPartnerInstance <string>] [-MirroringWitness <string>] [-PersistentVersionStoreFileGroup <string>] [-PrimaryFilePath <string>] [-RemoteDataArchiveCredential <string>] [-RemoteDataArchiveEndpoint <string>] [-RemoteDataArchiveLinkedServer <string>] [-RemoteDatabaseName <string>] [-ChangeTrackingRetentionPeriodUnits <RetentionPeriodUnits>] [-CompatibilityLevel <CompatibilityLevel>] [-ContainmentType <ContainmentType>] [-DelayedDurability <DelayedDurability>] [-FilestreamNonTransactedAccess <FilestreamNonTransactedAccessType>] [-MirroringSafetyLevel <MirroringSafetyLevel>] [-PageVerify <PageVerify>] [-RecoveryModel <RecoveryModel>] [-UserAccess <DatabaseUserAccess>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use ServerObjectSet as the default parameter set' {
            (Get-Command -Name 'Set-SqlDscDatabaseProperty').DefaultParameterSet | Should-Be 'ServerObjectSet'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Set-SqlDscDatabaseProperty'
                MockParameterSetName           = 'ServerObjectSet'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseProperty'
                MockParameterSetName           = 'DatabaseObjectSet'
                MockExpectedPipelineParameters = @('DatabaseObject')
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
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscDatabaseProperty').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscDatabaseProperty').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
