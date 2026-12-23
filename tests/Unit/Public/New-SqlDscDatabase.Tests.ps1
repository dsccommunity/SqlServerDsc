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
                return $mockNewObject
            }
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockServer, $mockNextServer)

            $mockNewObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')
            Add-Member -InputObject $mockNewObject -NotePropertyName MockWrites -NotePropertyValue 0
            Add-Member -InputObject $mockNewObject -MemberType ScriptMethod -Name Create -Force -Value {
                $this.MockWrites++
            }

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should skip the write on the failed server and process the next server' {
            $records = @($mockServers | New-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockNewObject
            $mockNewObject.MockWrites | Should-Be 1
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database' -and $ArgumentList[0] -eq $mockNextServer
            }
        }

        It 'Should let a guarded caller catch the refresh failure before either write' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | New-SqlDscDatabase -Name 'Sales' -Refresh -Force -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $mockNewObject.MockWrites | Should-Be 0
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Database'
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

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set Database' -ForEach @(
            @{
                ExpectedParameterSetName = 'Database'
                ExpectedCoreParameters = @('ServerObject', 'Name', 'Collation', 'CatalogCollation', 'CompatibilityLevel', 'RecoveryModel', 'OwnerName', 'IsLedger', 'FileGroup', 'Force', 'Refresh')
            }
        ) {
            $parameterSet = (Get-Command -Name 'New-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName }

            $parameterSet | Should-BeTruthy
            $parameterSet.Name | Should-Be $ExpectedParameterSetName

            # Verify core parameters are present
            foreach ($paramName in $ExpectedCoreParameters)
            {
                $parameterSet.Parameters.Name | Should-ContainCollection $paramName -Because "Parameter '$paramName' should be in the $ExpectedParameterSetName parameter set"
            }
        }

        It 'Should have additional database property parameters in Database parameter set' -ForEach @(
            @{
                PropertyType = 'SwitchParameter'
                SampleParameters = @('AutoClose', 'AutoShrink', 'ReadOnly', 'Trustworthy', 'EncryptionEnabled')
            }
            @{
                PropertyType = 'Integer'
                SampleParameters = @('MaxDop', 'TargetRecoveryTime', 'DefaultLanguage')
            }
            @{
                PropertyType = 'String'
                SampleParameters = @('PrimaryFilePath', 'FilestreamDirectoryName')
            }
            @{
                PropertyType = 'Enum'
                SampleParameters = @('ContainmentType', 'DelayedDurability', 'PageVerify', 'UserAccess')
            }
        ) {
            $databaseParameterSet = (Get-Command -Name 'New-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq 'Database' }

            foreach ($paramName in $SampleParameters)
            {
                $databaseParameterSet.Parameters.Name | Should-ContainCollection $paramName -Because "$PropertyType parameter '$paramName' should be available in the Database parameter set"
            }
        }

        It 'Should have the correct parameters in parameter set Snapshot' -ForEach @(
            @{
                ExpectedParameterSetName = 'Snapshot'
                ExpectedParameters = '-ServerObject <Server> -Name <string> -DatabaseSnapshotBaseName <string> [-FileGroup <DatabaseFileGroupSpec[]>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDatabase').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDatabase').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have DatabaseSnapshotBaseName as a mandatory parameter in Snapshot parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDatabase').Parameters['DatabaseSnapshotBaseName']
            $snapshotSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'Snapshot' }
            $snapshotSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have IsLedger as a parameter in Database parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDatabase').Parameters['IsLedger']
            $databaseSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'Database' }
            $databaseSetAttribute | Should-BeTruthy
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
            $result = @()
            $commandError = $null

            try
            {
                $null = New-SqlDscDatabase @parameters -OutVariable +result
            }
            catch [System.InvalidOperationException]
            {
                $commandError = $_
            }

            $commandError.FullyQualifiedErrorId | Should-Be 'NSD0002,New-SqlDscDatabase'
            $commandError.Exception.GetBaseException().Message | Should-Be $ExpectedMessage
            $result.Count | Should-Be 0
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
