[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    # Define test data for all database properties with sample values (needed at discovery time for ForEach)
    $testPropertyData = @{
        # Boolean Properties
        'AcceleratedRecoveryEnabled'                  = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'ActiveDirectory'                             = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'AnsiNullDefault'                             = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AnsiNullsEnabled'                            = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AnsiPaddingEnabled'                          = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AnsiWarningsEnabled'                         = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'ArithmeticAbortEnabled'                      = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AutoClose'                                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'AutoCreateIncrementalStatisticsEnabled'      = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AutoCreateStatisticsEnabled'                 = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'AutoShrink'                                  = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'AutoUpdateStatisticsAsync'                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'AutoUpdateStatisticsEnabled'                 = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'BrokerEnabled'                               = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'CaseSensitive'                               = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'ChangeTrackingAutoCleanUp'                   = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'ChangeTrackingEnabled'                       = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'CloseCursorsOnCommitEnabled'                 = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'ConcatenateNullYieldsNull'                   = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'DatabaseOwnershipChaining'                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'DataRetentionEnabled'                        = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'DateCorrelationOptimization'                 = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'DelayedDurability'                           = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DelayedDurability]::Disabled; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DelayedDurability]::Disabled }
        'EncryptionEnabled'                           = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'HasDatabaseEncryptionKey'                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'HasFileInCloud'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'HasMemoryOptimizedObjects'                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'HonorBrokerPriority'                         = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsAccessible'                                = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'IsDatabaseSnapshot'                          = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDatabaseSnapshotBase'                      = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbAccessAdmin'                             = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbBackupOperator'                          = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbDatareader'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbDatawriter'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbDdlAdmin'                                = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbDenyDatareader'                          = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbDenyDatawriter'                          = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbManager'                                 = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsDbOwner'                                   = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'IsDbSecurityAdmin'                           = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsFabricDatabase'                            = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsFullTextEnabled'                           = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsLedger'                                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsLoginManager'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsMailHost'                                  = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsManagementDataWarehouse'                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsMaxSizeApplicable'                         = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsMirroringEnabled'                          = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsParameterizationForced'                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsReadCommittedSnapshotOn'                   = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsSqlDw'                                     = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsSqlDwEdition'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsSystemObject'                              = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsVarDecimalStorageFormatEnabled'            = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'IsVarDecimalStorageFormatSupported'          = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'LegacyCardinalityEstimation'                 = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off }
        'LegacyCardinalityEstimationForSecondary'     = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off }
        'LocalCursorsDefault'                         = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'NestedTriggersEnabled'                       = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'NumericRoundAbortEnabled'                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'ParameterSniffing'                           = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On }
        'ParameterSniffingForSecondary'               = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On }
        'QueryOptimizerHotfixes'                      = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off }
        'QueryOptimizerHotfixesForSecondary'          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off }
        'QuotedIdentifiersEnabled'                    = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'ReadOnly'                                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'RecursiveTriggersEnabled'                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'RemoteDataArchiveEnabled'                    = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'RemoteDataArchiveUseFederatedServiceAccount' = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'TemporalHistoryRetentionEnabled'             = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }
        'TransformNoiseWords'                         = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'Trustworthy'                                 = @{ Type = 'Boolean'; TestValue = $false; ExpectedValue = $false }
        'WarnOnRename'                                = @{ Type = 'Boolean'; TestValue = $true; ExpectedValue = $true }

        # String Properties
        'AvailabilityGroupName'                       = @{ Type = 'String'; TestValue = 'TestAG'; ExpectedValue = 'TestAG' }
        'AzureServiceObjective'                       = @{ Type = 'String'; TestValue = 'S1'; ExpectedValue = 'S1' }
        'Collation'                                   = @{ Type = 'String'; TestValue = 'SQL_Latin1_General_CP1_CI_AS'; ExpectedValue = 'SQL_Latin1_General_CP1_CI_AS' }
        'DboLogin'                                    = @{ Type = 'String'; TestValue = 'sa'; ExpectedValue = 'sa' }
        'DefaultFileGroup'                            = @{ Type = 'String'; TestValue = 'PRIMARY'; ExpectedValue = 'PRIMARY' }
        'DefaultFileStreamFileGroup'                  = @{ Type = 'String'; TestValue = 'FileStreamGroup'; ExpectedValue = 'FileStreamGroup' }
        'DefaultFullTextCatalog'                      = @{ Type = 'String'; TestValue = 'TestCatalog'; ExpectedValue = 'TestCatalog' }
        'DefaultSchema'                               = @{ Type = 'String'; TestValue = 'dbo'; ExpectedValue = 'dbo' }
        'FilestreamDirectoryName'                     = @{ Type = 'String'; TestValue = 'TestDirectory'; ExpectedValue = 'TestDirectory' }
        'MirroringPartner'                            = @{ Type = 'String'; TestValue = 'TestPartner'; ExpectedValue = 'TestPartner' }
        'MirroringPartnerInstance'                    = @{ Type = 'String'; TestValue = 'TestInstance'; ExpectedValue = 'TestInstance' }
        'MirroringWitness'                            = @{ Type = 'String'; TestValue = 'TestWitness'; ExpectedValue = 'TestWitness' }
        'Owner'                                       = @{ Type = 'String'; TestValue = 'sa'; ExpectedValue = 'sa' }
        'PersistentVersionStoreFileGroup'             = @{ Type = 'String'; TestValue = 'PRIMARY'; ExpectedValue = 'PRIMARY' }
        'PrimaryFilePath'                             = @{ Type = 'String'; TestValue = 'C:\Data\'; ExpectedValue = 'C:\Data\' }
        'RemoteDataArchiveCredential'                 = @{ Type = 'String'; TestValue = 'TestCredential'; ExpectedValue = 'TestCredential' }
        'RemoteDataArchiveEndpoint'                   = @{ Type = 'String'; TestValue = 'https://test.endpoint.com'; ExpectedValue = 'https://test.endpoint.com' }
        'RemoteDataArchiveLinkedServer'               = @{ Type = 'String'; TestValue = 'TestLinkedServer'; ExpectedValue = 'TestLinkedServer' }
        'RemoteDatabaseName'                          = @{ Type = 'String'; TestValue = 'RemoteDB'; ExpectedValue = 'RemoteDB' }
        'UserName'                                    = @{ Type = 'String'; TestValue = 'TestUser'; ExpectedValue = 'TestUser' }

        # Integer Properties
        'ActiveConnections'                           = @{ Type = 'Int32'; TestValue = 5; ExpectedValue = 5 }
        'ChangeTrackingRetentionPeriod'               = @{ Type = 'Int32'; TestValue = 2; ExpectedValue = 2 }
        'DefaultFullTextLanguage'                     = @{ Type = 'Int32'; TestValue = 1033; ExpectedValue = 1033 }
        'DefaultLanguage'                             = @{ Type = 'Int32'; TestValue = 0; ExpectedValue = 0 }
        'ID'                                          = @{ Type = 'Int32'; TestValue = 5; ExpectedValue = 5 }
        'MaxDop'                                      = @{ Type = 'Int32'; TestValue = 0; ExpectedValue = 0 }
        'MaxDopForSecondary'                          = @{ Type = 'Int32'; TestValue = 0; ExpectedValue = 0 }
        'MirroringRedoQueueMaxSize'                   = @{ Type = 'Int32'; TestValue = 100; ExpectedValue = 100 }
        'MirroringRoleSequence'                       = @{ Type = 'Int32'; TestValue = 1; ExpectedValue = 1 }
        'MirroringSafetySequence'                     = @{ Type = 'Int32'; TestValue = 1; ExpectedValue = 1 }
        'MirroringTimeout'                            = @{ Type = 'Int32'; TestValue = 10; ExpectedValue = 10 }
        'TargetRecoveryTime'                          = @{ Type = 'Int32'; TestValue = 60; ExpectedValue = 60 }
        'TwoDigitYearCutoff'                          = @{ Type = 'Int32'; TestValue = 2049; ExpectedValue = 2049 }
        'Version'                                     = @{ Type = 'Int32'; TestValue = 904; ExpectedValue = 904 }

        # Enum Properties
        'AvailabilityDatabaseSynchronizationState'    = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.AvailabilityDatabaseSynchronizationState]::Synchronized; ExpectedValue = [Microsoft.SqlServer.Management.Smo.AvailabilityDatabaseSynchronizationState]::Synchronized }
        'CatalogCollation'                            = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.CatalogCollationType]::DatabaseDefault; ExpectedValue = [Microsoft.SqlServer.Management.Smo.CatalogCollationType]::DatabaseDefault }
        'ChangeTrackingRetentionPeriodUnits'          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.RetentionPeriodUnits]::Days; ExpectedValue = [Microsoft.SqlServer.Management.Smo.RetentionPeriodUnits]::Days }
        'CompatibilityLevel'                          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version150; ExpectedValue = [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version150 }
        'ContainmentType'                             = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.ContainmentType]::None; ExpectedValue = [Microsoft.SqlServer.Management.Smo.ContainmentType]::None }
        'DatabaseEngineEdition'                       = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Common.DatabaseEngineEdition]::Standard; ExpectedValue = [Microsoft.SqlServer.Management.Common.DatabaseEngineEdition]::Standard }
        'DatabaseEngineType'                          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Common.DatabaseEngineType]::Standalone; ExpectedValue = [Microsoft.SqlServer.Management.Common.DatabaseEngineType]::Standalone }
        'FilestreamNonTransactedAccess'               = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.FilestreamNonTransactedAccessType]::Off; ExpectedValue = [Microsoft.SqlServer.Management.Smo.FilestreamNonTransactedAccessType]::Off }
        'LogReuseWaitStatus'                          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.LogReuseWaitStatus]::Nothing; ExpectedValue = [Microsoft.SqlServer.Management.Smo.LogReuseWaitStatus]::Nothing }
        'MirroringSafetyLevel'                        = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.MirroringSafetyLevel]::Full; ExpectedValue = [Microsoft.SqlServer.Management.Smo.MirroringSafetyLevel]::Full }
        'MirroringStatus'                             = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.MirroringStatus]::None; ExpectedValue = [Microsoft.SqlServer.Management.Smo.MirroringStatus]::None }
        'MirroringWitnessStatus'                      = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.MirroringWitnessStatus]::None; ExpectedValue = [Microsoft.SqlServer.Management.Smo.MirroringWitnessStatus]::None }
        'ReplicationOptions'                          = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.ReplicationOptions]::None; ExpectedValue = [Microsoft.SqlServer.Management.Smo.ReplicationOptions]::None }
        'SnapshotIsolationState'                      = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.SnapshotIsolationState]::Disabled; ExpectedValue = [Microsoft.SqlServer.Management.Smo.SnapshotIsolationState]::Disabled }
        'State'                                       = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.SqlSmoState]::Existing; ExpectedValue = [Microsoft.SqlServer.Management.Smo.SqlSmoState]::Existing }
        'Status'                                      = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Normal }
        'PageVerify'                                  = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.PageVerify]::Checksum; ExpectedValue = [Microsoft.SqlServer.Management.Smo.PageVerify]::Checksum }
        'RecoveryModel'                               = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.RecoveryModel]::Full; ExpectedValue = [Microsoft.SqlServer.Management.Smo.RecoveryModel]::Full }
        'UserAccess'                                  = @{ Type = 'Enum'; TestValue = [Microsoft.SqlServer.Management.Smo.DatabaseUserAccess]::Multiple; ExpectedValue = [Microsoft.SqlServer.Management.Smo.DatabaseUserAccess]::Multiple }
    }

    # Create test cases array for ForEach (needed at discovery time)
    $script:testCases = @()
    foreach ($kvp in $testPropertyData.GetEnumerator())
    {
        $script:testCases += @{
            PropertyName  = $kvp.Key
            TestValue     = $kvp.Value.TestValue
            Type          = $kvp.Value.Type
            ExpectedValue = $kvp.Value.ExpectedValue
        }
    }

    # Create smaller test set for mismatch testing (first 10 properties)
    $script:mismatchTestCases = @()
    $counter = 0
    foreach ($kvp in $testPropertyData.GetEnumerator())
    {
        if ($counter -ge 10)
        {
            break
        }

        # Create a different test value based on type
        $differentValue = switch ($kvp.Value.Type)
        {
            'Boolean'
            {
                -not $kvp.Value.ExpectedValue
            }
            'String'
            {
                'DifferentValue'
            }
            'Int32'
            {
                $kvp.Value.ExpectedValue + 100
            }
            'Enum'
            {
                # For enum types, use a different valid enum value
                switch ($kvp.Key)
                {
                    'AvailabilityDatabaseSynchronizationState'
                    {
                        [Microsoft.SqlServer.Management.Smo.AvailabilityDatabaseSynchronizationState]::Synchronizing
                    }
                    'ChangeTrackingRetentionPeriodUnits'
                    {
                        [Microsoft.SqlServer.Management.Smo.RetentionPeriodUnits]::Hours
                    }
                    'CompatibilityLevel'
                    {
                        [Microsoft.SqlServer.Management.Smo.CompatibilityLevel]::Version140
                    }
                    'ContainmentType'
                    {
                        [Microsoft.SqlServer.Management.Smo.ContainmentType]::Partial
                    }
                    'DelayedDurability'
                    {
                        [Microsoft.SqlServer.Management.Smo.DelayedDurability]::Allowed
                    }
                    'DatabaseEngineEdition'
                    {
                        [Microsoft.SqlServer.Management.Common.DatabaseEngineEdition]::Enterprise
                    }
                    'DatabaseEngineType'
                    {
                        [Microsoft.SqlServer.Management.Common.DatabaseEngineType]::SqlAzureDatabase
                    }
                    'FilestreamNonTransactedAccess'
                    {
                        [Microsoft.SqlServer.Management.Smo.FilestreamNonTransactedAccessType]::ReadOnly
                    }
                    'LegacyCardinalityEstimation'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On
                    }
                    'LegacyCardinalityEstimationForSecondary'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On
                    }
                    'ParameterSniffing'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off
                    }
                    'ParameterSniffingForSecondary'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::Off
                    }
                    'QueryOptimizerHotfixes'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On
                    }
                    'QueryOptimizerHotfixesForSecondary'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseScopedConfigurationOnOff]::On
                    }
                    'LogReuseWaitStatus'
                    {
                        [Microsoft.SqlServer.Management.Smo.LogReuseWaitStatus]::LogBackup
                    }
                    'MirroringSafetyLevel'
                    {
                        [Microsoft.SqlServer.Management.Smo.MirroringSafetyLevel]::Off
                    }
                    'MirroringStatus'
                    {
                        [Microsoft.SqlServer.Management.Smo.MirroringStatus]::Suspended
                    }
                    'MirroringWitnessStatus'
                    {
                        [Microsoft.SqlServer.Management.Smo.MirroringWitnessStatus]::Disconnected
                    }
                    'ReplicationOptions'
                    {
                        [Microsoft.SqlServer.Management.Smo.ReplicationOptions]::Published
                    }
                    'SnapshotIsolationState'
                    {
                        [Microsoft.SqlServer.Management.Smo.SnapshotIsolationState]::Enabled
                    }
                    'State'
                    {
                        [Microsoft.SqlServer.Management.Smo.SqlSmoState]::Creating
                    }
                    'Status'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseStatus]::Offline
                    }
                    'PageVerify'
                    {
                        [Microsoft.SqlServer.Management.Smo.PageVerify]::None
                    }
                    'RecoveryModel'
                    {
                        [Microsoft.SqlServer.Management.Smo.RecoveryModel]::Simple
                    }
                    'UserAccess'
                    {
                        [Microsoft.SqlServer.Management.Smo.DatabaseUserAccess]::Single
                    }
                    default
                    {
                        'DifferentValue'
                    }
                }
            }
            default
            {
                'DifferentValue'
            }
        }

        $script:mismatchTestCases += @{
            PropertyName   = $kvp.Key
            DifferentValue = $differentValue
        }
        $counter++
    }
}

Describe 'Test-SqlDscDatabaseProperty' -Tag 'Public' {
    Context 'When the named database is missing' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Archive')
            $mockServer.Databases.Add($mockObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'Sales'
        }

        It 'Should report the error and return false by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                Test-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -AutoClose:$false
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeFalse
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the missing database error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                Test-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -AutoClose:$false -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
        }
    }

    Context 'When Get-SqlDscDatabase fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

    Context 'When using ServerObjectSet parameter set' {
        BeforeAll {
            $mockExistingDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version150' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'sa' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'AutoShrink' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'ReadOnly' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Trustworthy' -Value $false -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockExistingDatabase
                }
            } -Force

            $mockDatabaseObjectWithParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version150' -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'sa' -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $false -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'AutoShrink' -Value $false -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'ReadOnly' -Value $false -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'Trustworthy' -Value $false -Force
            $mockDatabaseObjectWithParent | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
        }

        It 'Should return true when database exists and no properties specified' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase'

            $result | Should-BeTrue
        }

        It 'Should return true when single property matches' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Collation 'SQL_Latin1_General_CP1_CI_AS'

            $result | Should-BeTrue
        }

        It 'Should return false when single property does not match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Collation 'Different_Collation'

            $result | Should-BeFalse
        }

        It 'Should return true when multiple properties match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Collation 'SQL_Latin1_General_CP1_CI_AS' -CompatibilityLevel 'Version150' -Owner 'sa'

            $result | Should-BeTrue
        }

        It 'Should return false when one of multiple properties does not match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Collation 'SQL_Latin1_General_CP1_CI_AS' -CompatibilityLevel 'Version140' -Owner 'sa'

            $result | Should-BeFalse
        }

        It 'Should return true when boolean property matches' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -AutoClose:$false

            $result | Should-BeTrue
        }

        It 'Should return false when boolean property does not match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -AutoClose:$true

            $result | Should-BeFalse
        }

        It 'Should pass Refresh parameter to Get-SqlDscDatabase when specified' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockExistingDatabase
            }

            Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should not pass Refresh parameter to Get-SqlDscDatabase when not specified' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockExistingDatabase
            }

            Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase'

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                -not $PSBoundParameters.ContainsKey('Refresh')
            } -Scope It -Times 1
        }
    }

    Context 'When using DatabaseObjectSet parameter set' {
        BeforeAll {
            $mockExistingDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Collation' -Value 'SQL_Latin1_General_CP1_CI_AS' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'CompatibilityLevel' -Value 'Version150' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Owner' -Value 'sa' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'AutoClose' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'AutoShrink' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'ReadOnly' -Value $false -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Trustworthy' -Value $false -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
        }

        It 'Should return true when no properties specified' {
            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockExistingDatabase

            $result | Should-BeTrue
        }

        It 'Should return true when single property matches' {
            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockExistingDatabase -Collation 'SQL_Latin1_General_CP1_CI_AS'

            $result | Should-BeTrue
        }

        It 'Should return false when single property does not match' {
            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockExistingDatabase -Collation 'Different_Collation'

            $result | Should-BeFalse
        }

        It 'Should return true when multiple properties match' {
            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockExistingDatabase -Collation 'SQL_Latin1_General_CP1_CI_AS' -CompatibilityLevel 'Version150' -Owner 'sa'

            $result | Should-BeTrue
        }

        It 'Should return false when one of multiple properties does not match' {
            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockExistingDatabase -Collation 'SQL_Latin1_General_CP1_CI_AS' -CompatibilityLevel 'Version140' -Owner 'sa'

            $result | Should-BeFalse
        }

        It 'Should accept pipeline input' {
            $result = $mockExistingDatabase | Test-SqlDscDatabaseProperty -Collation 'SQL_Latin1_General_CP1_CI_AS'

            $result | Should-BeTrue
        }

        Context 'When Remove-CommonParameter fails' {
            BeforeAll {
                Mock -CommandName Remove-CommonParameter -MockWith {
                    throw [System.InvalidOperationException]::new('Parameter filtering failed')
                }
            }

            It 'Should stop the pipeline on the first database even with ErrorAction Continue' {
                $filterError = {
                    $mockExistingDatabase, $mockExistingDatabase |
                        Test-SqlDscDatabaseProperty -RecoveryModel 'Full' -ErrorAction 'Continue'
                } | Should-Throw -ExceptionMessage 'Parameter filtering failed'

                $filterError.Exception | Should-HaveType ([System.InvalidOperationException])
                Should-Invoke -CommandName Remove-CommonParameter -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ErrorAction -eq 'Stop'
                }
            }
        }
    }

    Context 'When testing string properties that may come from enums' {
        BeforeAll {
            $mockExistingDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'RecoveryModel' -Value 'Full' -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockExistingDatabase
                }
            } -Force
        }

        It 'Should handle string properties correctly when they match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -RecoveryModel 'Full'

            $result | Should-BeTrue
        }

        It 'Should handle string properties correctly when they do not match' {
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'TestDatabase' -RecoveryModel 'Simple'

            $result | Should-BeFalse
        }
    }

    Context 'When testing a property that does not exist on the database object' {
        BeforeDiscovery {
            $missingPropertyCases = @(
                @{
                    Scenario           = 'the unavailable property alone'
                    PropertyParameters = [ordered] @{ Size = 50 }
                }
                @{
                    Scenario           = 'the unavailable property before a match'
                    PropertyParameters = [ordered] @{
                        Size      = 50
                        Collation = 'SQL_Latin1_General_CP1_CI_AS'
                    }
                }
                @{
                    Scenario           = 'a match before the unavailable property'
                    PropertyParameters = [ordered] @{
                        Collation = 'SQL_Latin1_General_CP1_CI_AS'
                        Size      = 50
                    }
                }
                @{
                    Scenario           = 'the unavailable property before a mismatch'
                    PropertyParameters = [ordered] @{
                        Size      = 50
                        Collation = 'Latin1_General_CS_AS'
                    }
                }
                @{
                    Scenario           = 'a mismatch before the unavailable property'
                    PropertyParameters = [ordered] @{
                        Collation = 'Latin1_General_CS_AS'
                        Size      = 50
                    }
                }
            )

            $mixedPropertyCases = @(
                @{ Scenario = 'a match'; ExpectedCollation = 'SQL_Latin1_General_CP1_CI_AS' }
                @{ Scenario = 'a mismatch'; ExpectedCollation = 'Latin1_General_CS_AS' }
            )
        }

        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new('TestInstance')
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'MinimalDatabase')
            $mockDatabase.Collation = 'SQL_Latin1_General_CP1_CI_AS'
            $mockServerObject.Databases.Add($mockDatabase)

            $messageTemplate = InModuleScope -ScriptBlock { $script:localizedData.DatabaseProperty_PropertyNotFound }
            $expectedMessage = $messageTemplate -f 'Size', $mockDatabase.Name
        }

        It 'Should report the error and return false for <Scenario> by default' -ForEach $missingPropertyCases {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                Test-SqlDscDatabaseProperty -ServerObject $mockServerObject -Name 'MinimalDatabase' @PropertyParameters
            }

            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeFalse
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'TSDDP0001,Test-SqlDscDatabaseProperty'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].CategoryInfo.Category | Should-Be 'InvalidArgument'
            $result.Errors[0].TargetObject | Should-Be 'Size'
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the missing property error with ErrorAction Stop' {
            $parameters = @{
                ServerObject = $mockServerObject
                Name         = 'MinimalDatabase'
                Collation    = 'Latin1_General_CS_AS'
                Size         = 50
                ErrorAction  = 'Stop'
            }
            $caughtError = $null

            try
            {
                $null = Test-SqlDscDatabaseProperty @parameters
            }
            catch
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'TSDDP0001,Test-SqlDscDatabaseProperty'
            $caughtError.Exception.Message | Should-Be $expectedMessage
            $caughtError.CategoryInfo.Category | Should-Be 'InvalidArgument'
            $caughtError.TargetObject | Should-Be 'Size'
        }

        It 'Should return false and capture the error for an unavailable property with <Scenario>' -ForEach $mixedPropertyCases {
            $parameters = @{
                ServerObject  = $mockServerObject
                Name          = 'MinimalDatabase'
                Size          = 50
                Collation     = $ExpectedCollation
                ErrorAction   = 'SilentlyContinue'
                ErrorVariable = 'propertyErrors'
            }

            $result = @(Test-SqlDscDatabaseProperty @parameters)

            $result.Count | Should-Be 1
            $result[0] | Should-BeFalse
            $propertyErrors.Count | Should-Be 1
            $propertyErrors[0].FullyQualifiedErrorId | Should-Be 'TSDDP0001,Test-SqlDscDatabaseProperty'
            $propertyErrors[0].TargetObject | Should-Be 'Size'
        }

        It 'Should return an independent result for the next database object by default' {
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'NextDatabase')
            $mockNextDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Size' -Value 50

            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockDatabase, $mockNextDatabase | Test-SqlDscDatabaseProperty -Size 50
            }

            $result.Output.Count | Should-Be 2
            $result.Output[0] | Should-BeFalse
            $result.Output[1] | Should-BeTrue
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Continued | Should-BeTrue
        }
    }

    Context 'When a requested property has a null value' {
        It 'Should return true for an empty expected value without reporting an error' {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new('TestInstance')
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'TestDatabase')
            $mockDatabase | Add-Member -MemberType 'NoteProperty' -Name 'AzureEdition' -Value $null

            $result = Test-SqlDscDatabaseProperty -DatabaseObject $mockDatabase -AzureEdition '' -ErrorAction 'Stop'

            $result | Should-BeTrue
        }
    }

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObjectSet'
                ExpectedParameters       = '-ServerObject <Server> -Name <string> [-Refresh] [-AcceleratedRecoveryEnabled] [-ActiveDirectory] [-AnsiNullDefault] [-AnsiNullsEnabled] [-AnsiPaddingEnabled] [-AnsiWarningsEnabled] [-ArithmeticAbortEnabled] [-AutoClose] [-AutoCreateIncrementalStatisticsEnabled] [-AutoCreateStatisticsEnabled] [-AutoShrink] [-AutoUpdateStatisticsAsync] [-AutoUpdateStatisticsEnabled] [-BrokerEnabled] [-CaseSensitive] [-ChangeTrackingAutoCleanUp] [-ChangeTrackingEnabled] [-CloseCursorsOnCommitEnabled] [-ConcatenateNullYieldsNull] [-DatabaseOwnershipChaining] [-DataRetentionEnabled] [-DateCorrelationOptimization] [-DelayedDurability <DelayedDurability>] [-EncryptionEnabled] [-HasDatabaseEncryptionKey] [-HasFileInCloud] [-HasMemoryOptimizedObjects] [-HonorBrokerPriority] [-IsAccessible] [-IsDatabaseSnapshot] [-IsDatabaseSnapshotBase] [-IsDbAccessAdmin] [-IsDbBackupOperator] [-IsDbDataReader] [-IsDbDataWriter] [-IsDbDdlAdmin] [-IsDbDenyDataReader] [-IsDbDenyDataWriter] [-IsDbManager] [-IsDbOwner] [-IsDbSecurityAdmin] [-IsFabricDatabase] [-IsFullTextEnabled] [-IsLedger] [-IsLoginManager] [-IsMailHost] [-IsManagementDataWarehouse] [-IsMaxSizeApplicable] [-IsMirroringEnabled] [-IsParameterizationForced] [-IsReadCommittedSnapshotOn] [-IsSqlDw] [-IsSqlDwEdition] [-IsSystemObject] [-IsVarDecimalStorageFormatEnabled] [-IsVarDecimalStorageFormatSupported] [-LegacyCardinalityEstimation <DatabaseScopedConfigurationOnOff>] [-LegacyCardinalityEstimationForSecondary <DatabaseScopedConfigurationOnOff>] [-LocalCursorsDefault] [-NestedTriggersEnabled] [-NumericRoundAbortEnabled] [-ParameterSniffing <DatabaseScopedConfigurationOnOff>] [-ParameterSniffingForSecondary <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixes <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixesForSecondary <DatabaseScopedConfigurationOnOff>] [-QuotedIdentifiersEnabled] [-ReadOnly] [-RecursiveTriggersEnabled] [-RemoteDataArchiveEnabled] [-RemoteDataArchiveUseFederatedServiceAccount] [-TemporalHistoryRetentionEnabled] [-TransformNoiseWords] [-Trustworthy] [-WarnOnRename] [-ActiveConnections <int>] [-ChangeTrackingRetentionPeriod <int>] [-DefaultFullTextLanguage <int>] [-DefaultLanguage <int>] [-ID <int>] [-MaxDop <int>] [-MaxDopForSecondary <int>] [-MirroringRedoQueueMaxSize <int>] [-MirroringRoleSequence <int>] [-MirroringSafetySequence <int>] [-MirroringTimeout <int>] [-TargetRecoveryTime <int>] [-TwoDigitYearCutoff <int>] [-Version <int>] [-IndexSpaceUsage <long>] [-MaxSizeInBytes <long>] [-MemoryAllocatedToMemoryOptimizedObjectsInKB <long>] [-MemoryUsedByMemoryOptimizedObjectsInKB <long>] [-MirroringFailoverLogSequenceNumber <long>] [-PersistentVersionStoreSizeKB <long>] [-SpaceAvailable <long>] [-Size <double>] [-AvailabilityGroupName <string>] [-AzureServiceObjective <string>] [-CatalogCollation <string>] [-Collation <string>] [-DboLogin <string>] [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-DefaultSchema <string>] [-FilestreamDirectoryName <string>] [-MirroringPartner <string>] [-MirroringPartnerInstance <string>] [-MirroringWitness <string>] [-Owner <string>] [-PersistentVersionStoreFileGroup <string>] [-PrimaryFilePath <string>] [-RemoteDataArchiveCredential <string>] [-RemoteDataArchiveEndpoint <string>] [-RemoteDataArchiveLinkedServer <string>] [-RemoteDatabaseName <string>] [-UserName <string>] [-AzureEdition <string>] [-CreateDate <datetime>] [-LastBackupDate <datetime>] [-LastDifferentialBackupDate <datetime>] [-LastGoodCheckDbTime <datetime>] [-LastLogBackupDate <datetime>] [-DatabaseGuid <guid>] [-MirroringID <guid>] [-RecoveryForkGuid <guid>] [-ServiceBrokerGuid <guid>] [-AvailabilityDatabaseSynchronizationState <AvailabilityDatabaseSynchronizationState>] [-ChangeTrackingRetentionPeriodUnits <RetentionPeriodUnits>] [-CompatibilityLevel <CompatibilityLevel>] [-ContainmentType <ContainmentType>] [-DatabaseEngineEdition <DatabaseEngineEdition>] [-DatabaseEngineType <DatabaseEngineType>] [-FilestreamNonTransactedAccess <FilestreamNonTransactedAccessType>] [-LogReuseWaitStatus <LogReuseWaitStatus>] [-MirroringSafetyLevel <MirroringSafetyLevel>] [-MirroringStatus <MirroringStatus>] [-MirroringWitnessStatus <MirroringWitnessStatus>] [-PageVerify <PageVerify>] [-RecoveryModel <RecoveryModel>] [-ReplicationOptions <ReplicationOptions>] [-SnapshotIsolationState <SnapshotIsolationState>] [-State <SqlSmoState>] [-Status <DatabaseStatus>] [-UserAccess <DatabaseUserAccess>] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSet'
                ExpectedParameters       = '-DatabaseObject <Database> [-AcceleratedRecoveryEnabled] [-ActiveDirectory] [-AnsiNullDefault] [-AnsiNullsEnabled] [-AnsiPaddingEnabled] [-AnsiWarningsEnabled] [-ArithmeticAbortEnabled] [-AutoClose] [-AutoCreateIncrementalStatisticsEnabled] [-AutoCreateStatisticsEnabled] [-AutoShrink] [-AutoUpdateStatisticsAsync] [-AutoUpdateStatisticsEnabled] [-BrokerEnabled] [-CaseSensitive] [-ChangeTrackingAutoCleanUp] [-ChangeTrackingEnabled] [-CloseCursorsOnCommitEnabled] [-ConcatenateNullYieldsNull] [-DatabaseOwnershipChaining] [-DataRetentionEnabled] [-DateCorrelationOptimization] [-DelayedDurability <DelayedDurability>] [-EncryptionEnabled] [-HasDatabaseEncryptionKey] [-HasFileInCloud] [-HasMemoryOptimizedObjects] [-HonorBrokerPriority] [-IsAccessible] [-IsDatabaseSnapshot] [-IsDatabaseSnapshotBase] [-IsDbAccessAdmin] [-IsDbBackupOperator] [-IsDbDataReader] [-IsDbDataWriter] [-IsDbDdlAdmin] [-IsDbDenyDataReader] [-IsDbDenyDataWriter] [-IsDbManager] [-IsDbOwner] [-IsDbSecurityAdmin] [-IsFabricDatabase] [-IsFullTextEnabled] [-IsLedger] [-IsLoginManager] [-IsMailHost] [-IsManagementDataWarehouse] [-IsMaxSizeApplicable] [-IsMirroringEnabled] [-IsParameterizationForced] [-IsReadCommittedSnapshotOn] [-IsSqlDw] [-IsSqlDwEdition] [-IsSystemObject] [-IsVarDecimalStorageFormatEnabled] [-IsVarDecimalStorageFormatSupported] [-LegacyCardinalityEstimation <DatabaseScopedConfigurationOnOff>] [-LegacyCardinalityEstimationForSecondary <DatabaseScopedConfigurationOnOff>] [-LocalCursorsDefault] [-NestedTriggersEnabled] [-NumericRoundAbortEnabled] [-ParameterSniffing <DatabaseScopedConfigurationOnOff>] [-ParameterSniffingForSecondary <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixes <DatabaseScopedConfigurationOnOff>] [-QueryOptimizerHotfixesForSecondary <DatabaseScopedConfigurationOnOff>] [-QuotedIdentifiersEnabled] [-ReadOnly] [-RecursiveTriggersEnabled] [-RemoteDataArchiveEnabled] [-RemoteDataArchiveUseFederatedServiceAccount] [-TemporalHistoryRetentionEnabled] [-TransformNoiseWords] [-Trustworthy] [-WarnOnRename] [-ActiveConnections <int>] [-ChangeTrackingRetentionPeriod <int>] [-DefaultFullTextLanguage <int>] [-DefaultLanguage <int>] [-ID <int>] [-MaxDop <int>] [-MaxDopForSecondary <int>] [-MirroringRedoQueueMaxSize <int>] [-MirroringRoleSequence <int>] [-MirroringSafetySequence <int>] [-MirroringTimeout <int>] [-TargetRecoveryTime <int>] [-TwoDigitYearCutoff <int>] [-Version <int>] [-IndexSpaceUsage <long>] [-MaxSizeInBytes <long>] [-MemoryAllocatedToMemoryOptimizedObjectsInKB <long>] [-MemoryUsedByMemoryOptimizedObjectsInKB <long>] [-MirroringFailoverLogSequenceNumber <long>] [-PersistentVersionStoreSizeKB <long>] [-SpaceAvailable <long>] [-Size <double>] [-AvailabilityGroupName <string>] [-AzureServiceObjective <string>] [-CatalogCollation <string>] [-Collation <string>] [-DboLogin <string>] [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-DefaultSchema <string>] [-FilestreamDirectoryName <string>] [-MirroringPartner <string>] [-MirroringPartnerInstance <string>] [-MirroringWitness <string>] [-Owner <string>] [-PersistentVersionStoreFileGroup <string>] [-PrimaryFilePath <string>] [-RemoteDataArchiveCredential <string>] [-RemoteDataArchiveEndpoint <string>] [-RemoteDataArchiveLinkedServer <string>] [-RemoteDatabaseName <string>] [-UserName <string>] [-AzureEdition <string>] [-CreateDate <datetime>] [-LastBackupDate <datetime>] [-LastDifferentialBackupDate <datetime>] [-LastGoodCheckDbTime <datetime>] [-LastLogBackupDate <datetime>] [-DatabaseGuid <guid>] [-MirroringID <guid>] [-RecoveryForkGuid <guid>] [-ServiceBrokerGuid <guid>] [-AvailabilityDatabaseSynchronizationState <AvailabilityDatabaseSynchronizationState>] [-ChangeTrackingRetentionPeriodUnits <RetentionPeriodUnits>] [-CompatibilityLevel <CompatibilityLevel>] [-ContainmentType <ContainmentType>] [-DatabaseEngineEdition <DatabaseEngineEdition>] [-DatabaseEngineType <DatabaseEngineType>] [-FilestreamNonTransactedAccess <FilestreamNonTransactedAccessType>] [-LogReuseWaitStatus <LogReuseWaitStatus>] [-MirroringSafetyLevel <MirroringSafetyLevel>] [-MirroringStatus <MirroringStatus>] [-MirroringWitnessStatus <MirroringWitnessStatus>] [-PageVerify <PageVerify>] [-RecoveryModel <RecoveryModel>] [-ReplicationOptions <ReplicationOptions>] [-SnapshotIsolationState <SnapshotIsolationState>] [-State <SqlSmoState>] [-Status <DatabaseStatus>] [-UserAccess <DatabaseUserAccess>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscDatabaseProperty').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscDatabaseProperty').Parameters['ServerObject']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscDatabaseProperty').Parameters['Name']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have DatabaseObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscDatabaseProperty').Parameters['DatabaseObject']

            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }
    }

    Context 'When testing database property parameters' {
        BeforeAll {
            # Create mock database using the SMO stub - properties are already set to expected values
            $mockDatabaseWithAllProperties = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseWithAllProperties.Name = 'TestDatabase'

            $mockServerObjectForAll = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectForAll.InstanceName = 'TestInstance'
            $mockServerObjectForAll | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseWithAllProperties
                }
            } -Force
        }

        It 'Should have parameter <ParameterName> available' -ForEach @(
            @{ ParameterName = 'AcceleratedRecoveryEnabled' }
            @{ ParameterName = 'ActiveDirectory' }
            @{ ParameterName = 'AnsiNullDefault' }
            @{ ParameterName = 'AnsiNullsEnabled' }
            @{ ParameterName = 'AnsiPaddingEnabled' }
            @{ ParameterName = 'AnsiWarningsEnabled' }
            @{ ParameterName = 'ArithmeticAbortEnabled' }
            @{ ParameterName = 'AutoClose' }
            @{ ParameterName = 'AutoCreateIncrementalStatisticsEnabled' }
            @{ ParameterName = 'AutoCreateStatisticsEnabled' }
            @{ ParameterName = 'AutoShrink' }
            @{ ParameterName = 'AutoUpdateStatisticsAsync' }
            @{ ParameterName = 'AutoUpdateStatisticsEnabled' }
            @{ ParameterName = 'BrokerEnabled' }
            @{ ParameterName = 'CaseSensitive' }
            @{ ParameterName = 'ChangeTrackingAutoCleanUp' }
            @{ ParameterName = 'ChangeTrackingEnabled' }
            @{ ParameterName = 'CloseCursorsOnCommitEnabled' }
            @{ ParameterName = 'ConcatenateNullYieldsNull' }
            @{ ParameterName = 'DatabaseOwnershipChaining' }
            @{ ParameterName = 'DataRetentionEnabled' }
            @{ ParameterName = 'DateCorrelationOptimization' }
            @{ ParameterName = 'DelayedDurability' }
            @{ ParameterName = 'EncryptionEnabled' }
            @{ ParameterName = 'HasDatabaseEncryptionKey' }
            @{ ParameterName = 'HasFileInCloud' }
            @{ ParameterName = 'HasMemoryOptimizedObjects' }
            @{ ParameterName = 'HonorBrokerPriority' }
            @{ ParameterName = 'IsAccessible' }
            @{ ParameterName = 'IsDatabaseSnapshot' }
            @{ ParameterName = 'IsDatabaseSnapshotBase' }
            @{ ParameterName = 'IsDbAccessAdmin' }
            @{ ParameterName = 'IsDbBackupOperator' }
            @{ ParameterName = 'IsDbDataReader' }
            @{ ParameterName = 'IsDbDataWriter' }
            @{ ParameterName = 'IsDbDdlAdmin' }
            @{ ParameterName = 'IsDbDenyDataReader' }
            @{ ParameterName = 'IsDbDenyDataWriter' }
            @{ ParameterName = 'IsDbManager' }
            @{ ParameterName = 'IsDbOwner' }
            @{ ParameterName = 'IsDbSecurityAdmin' }
            @{ ParameterName = 'IsFabricDatabase' }
            @{ ParameterName = 'IsFullTextEnabled' }
            @{ ParameterName = 'IsLedger' }
            @{ ParameterName = 'IsLoginManager' }
            @{ ParameterName = 'IsMailHost' }
            @{ ParameterName = 'IsManagementDataWarehouse' }
            @{ ParameterName = 'IsMaxSizeApplicable' }
            @{ ParameterName = 'IsMirroringEnabled' }
            @{ ParameterName = 'IsParameterizationForced' }
            @{ ParameterName = 'IsReadCommittedSnapshotOn' }
            @{ ParameterName = 'IsSqlDw' }
            @{ ParameterName = 'IsSqlDwEdition' }
            @{ ParameterName = 'IsSystemObject' }
            @{ ParameterName = 'IsVarDecimalStorageFormatEnabled' }
            @{ ParameterName = 'IsVarDecimalStorageFormatSupported' }
            @{ ParameterName = 'LegacyCardinalityEstimation' }
            @{ ParameterName = 'LegacyCardinalityEstimationForSecondary' }
            @{ ParameterName = 'LocalCursorsDefault' }
            @{ ParameterName = 'NestedTriggersEnabled' }
            @{ ParameterName = 'NumericRoundAbortEnabled' }
            @{ ParameterName = 'ParameterSniffing' }
            @{ ParameterName = 'ParameterSniffingForSecondary' }
            @{ ParameterName = 'QueryOptimizerHotfixes' }
            @{ ParameterName = 'QueryOptimizerHotfixesForSecondary' }
            @{ ParameterName = 'QuotedIdentifiersEnabled' }
            @{ ParameterName = 'ReadOnly' }
            @{ ParameterName = 'RecursiveTriggersEnabled' }
            @{ ParameterName = 'RemoteDataArchiveEnabled' }
            @{ ParameterName = 'RemoteDataArchiveUseFederatedServiceAccount' }
            @{ ParameterName = 'TemporalHistoryRetentionEnabled' }
            @{ ParameterName = 'TransformNoiseWords' }
            @{ ParameterName = 'Trustworthy' }
            @{ ParameterName = 'WarnOnRename' }
            @{ ParameterName = 'AvailabilityGroupName' }
            @{ ParameterName = 'AzureServiceObjective' }
            @{ ParameterName = 'CatalogCollation' }
            @{ ParameterName = 'Collation' }
            @{ ParameterName = 'DboLogin' }
            @{ ParameterName = 'DefaultFileGroup' }
            @{ ParameterName = 'DefaultFileStreamFileGroup' }
            @{ ParameterName = 'DefaultFullTextCatalog' }
            @{ ParameterName = 'DefaultSchema' }
            @{ ParameterName = 'FilestreamDirectoryName' }
            @{ ParameterName = 'MirroringPartner' }
            @{ ParameterName = 'MirroringPartnerInstance' }
            @{ ParameterName = 'MirroringWitness' }
            @{ ParameterName = 'Name' }
            @{ ParameterName = 'Owner' }
            @{ ParameterName = 'PersistentVersionStoreFileGroup' }
            @{ ParameterName = 'PrimaryFilePath' }
            @{ ParameterName = 'RemoteDataArchiveCredential' }
            @{ ParameterName = 'RemoteDataArchiveEndpoint' }
            @{ ParameterName = 'RemoteDataArchiveLinkedServer' }
            @{ ParameterName = 'RemoteDatabaseName' }
            @{ ParameterName = 'UserName' }
            @{ ParameterName = 'ActiveConnections' }
            @{ ParameterName = 'ChangeTrackingRetentionPeriod' }
            @{ ParameterName = 'DefaultFullTextLanguage' }
            @{ ParameterName = 'DefaultLanguage' }
            @{ ParameterName = 'ID' }
            @{ ParameterName = 'MaxDop' }
            @{ ParameterName = 'MaxDopForSecondary' }
            @{ ParameterName = 'MirroringRedoQueueMaxSize' }
            @{ ParameterName = 'MirroringRoleSequence' }
            @{ ParameterName = 'MirroringSafetySequence' }
            @{ ParameterName = 'MirroringTimeout' }
            @{ ParameterName = 'TargetRecoveryTime' }
            @{ ParameterName = 'TwoDigitYearCutoff' }
            @{ ParameterName = 'Version' }
            @{ ParameterName = 'AvailabilityDatabaseSynchronizationState' }
            @{ ParameterName = 'ChangeTrackingRetentionPeriodUnits' }
            @{ ParameterName = 'CompatibilityLevel' }
            @{ ParameterName = 'ContainmentType' }
            @{ ParameterName = 'FilestreamNonTransactedAccess' }
            @{ ParameterName = 'PageVerify' }
            @{ ParameterName = 'RecoveryModel' }
            @{ ParameterName = 'UserAccess' }
        ) {
            $command = Get-Command -Name 'Test-SqlDscDatabaseProperty'
            $command.Parameters.Keys | Should-ContainCollection $ParameterName
        }

        It 'Should return true when property <PropertyName> matches expected value' -ForEach $script:testCases {
            # Create parameter hashtable
            $params = @{
                ServerObject  = $mockServerObjectForAll
                Name          = 'TestDatabase'
                $PropertyName = $TestValue
            }

            $result = Test-SqlDscDatabaseProperty @params
            $result | Should-BeTrue -Because "Property '$PropertyName' with value '$TestValue' should match"
        }

        It 'Should return false when property <PropertyName> does not match expected value' -ForEach $script:mismatchTestCases {
            # Create parameter hashtable with different value
            $params = @{
                ServerObject  = $mockServerObjectForAll
                Name          = 'TestDatabase'
                $PropertyName = $DifferentValue
            }

            $result = Test-SqlDscDatabaseProperty @params
            $result | Should-BeFalse -Because "Property '$PropertyName' with different value should not match"
        }

        It 'Should test multiple properties together and return true when all match' {
            # Test a combination of different property types
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObjectForAll -Name 'TestDatabase' `
                -Collation 'SQL_Latin1_General_CP1_CI_AS' `
                -AutoClose:$false `
                -MaxDop 0 `
                -RecoveryModel 'Full' `
                -Owner 'sa'

            $result | Should-BeTrue
        }

        It 'Should test multiple properties together and return false when one does not match' {
            # Test a combination where one property doesn't match
            $result = Test-SqlDscDatabaseProperty -ServerObject $mockServerObjectForAll -Name 'TestDatabase' `
                -Collation 'SQL_Latin1_General_CP1_CI_AS' `
                -AutoClose:$true `
                -MaxDop 0 `
                -RecoveryModel 'Full' `
                -Owner 'sa'

            $result | Should-BeFalse
        }
    }
}
