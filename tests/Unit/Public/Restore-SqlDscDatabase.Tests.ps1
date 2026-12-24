[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Restore-SqlDscDatabase' -Tag 'Public' {
    BeforeDiscovery {
        $preflightFailures = @(
            @{
                Condition       = 'the database collection is unavailable'
                ExpectedErrorId = 'NullArray'
            }
            @{
                Condition       = 'the database already exists'
                ExpectedErrorId = 'RSDD0001'
            }
        )
    }

    Context 'When <Condition>' -ForEach $preflightFailures {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()

            if ($ExpectedErrorId -eq 'NullArray')
            {
                $mockServer.Databases = $null
            }
            else
            {
                $mockServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales'))
            }

            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)
            $mockRestoreParameters = @{
                Name       = 'Sales'
                BackupFile = 'Sales.bak'
                Force      = $true
                PassThru   = $true
            }

            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestoreServers = [System.Collections.Generic.List[object]]::new()
            Add-Member -InputObject $mockRestore -MemberType ScriptMethod -Name SqlRestore -Force -Value {
                param ($mockTargetServer)

                $mockRestoreServers.Add($mockTargetServer)
            }

            Mock -CommandName New-Object -MockWith {
                & (Get-Command -Name New-Object -CommandType Cmdlet) @PesterBoundParameters
            }

            Mock -CommandName New-Object -MockWith {
                $mockRestore
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeNull
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].FullyQualifiedErrorId | Should-Be "$ExpectedErrorId,Restore-SqlDscDatabase"
            $mockResult[2] | Should-BeNull
            $mockRestoreServers.Count | Should-Be 2
            $mockRestoreServers[0] | Should-BeSame $mockFirstServer
            $mockRestoreServers[1] | Should-BeSame $mockNextServer
            $mockFirstServer.Databases.RefreshCalls | Should-Be 1
            $mockNextServer.Databases.RefreshCalls | Should-Be 1
            Should-Invoke -CommandName New-Object -Exactly -Times 2 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.FullyQualifiedErrorId | Should-Be "$ExpectedErrorId,Restore-SqlDscDatabase"
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeNull
            $mockRestoreServers.Count | Should-Be 1
            $mockRestoreServers[0] | Should-BeSame $mockFirstServer
            $mockFirstServer.Databases.RefreshCalls | Should-Be 1
            $mockNextServer.Databases.RefreshCalls | Should-Be 0
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }
    }

    Context 'When SqlRestore fails' {
        BeforeAll {
            $mockRestoreParameters = @{
                BackupFile      = 'Sales.bak'
                Name            = 'Sales'
                Force           = $true
                PassThru        = $true
                ReplaceDatabase = $true
            }

            Mock -CommandName New-Object -MockWith {
                & (Get-Command -Name New-Object -CommandType Cmdlet) @PesterBoundParameters
            }

            Mock -CommandName New-Object -MockWith {
                $mockRestores.Dequeue()
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockFirstServer.Databases.Add($mockFirstDatabase)
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')
            $mockNextServer.Databases.Add($mockNextDatabase)
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestore.MockShouldThrowOnSqlRestore = $true
            $mockNextRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestores = [System.Collections.Generic.Queue[object]]::new()
            $mockFirstRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestores.Enqueue($mockFirstRestore)
            $mockRestores.Enqueue($mockRestore)
            $mockRestores.Enqueue($mockNextRestore)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].FullyQualifiedErrorId | Should-Be 'RSDD0003,Restore-SqlDscDatabase'
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Simulated SqlRestore() failure for testing purposes.'
            $mockResult[2] | Should-BeSame $mockNextDatabase
            $mockFirstRestore.MockSqlRestoreCalled | Should-Be 1
            $mockRestore.MockSqlRestoreCalled | Should-Be 1
            $mockServer.Databases.RefreshCalls | Should-Be 0
            $mockNextRestore.MockSqlRestoreCalled | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.FullyQualifiedErrorId | Should-Be 'RSDD0003,Restore-SqlDscDatabase'
            $mockError.Exception.GetBaseException().Message | Should-Be 'Simulated SqlRestore() failure for testing purposes.'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockFirstRestore.MockSqlRestoreCalled | Should-Be 1
            $mockRestore.MockSqlRestoreCalled | Should-Be 1
            $mockServer.Databases.RefreshCalls | Should-Be 0
            $mockNextRestore.MockSqlRestoreCalled | Should-Be 0
        }
    }

    BeforeDiscovery {
        $refreshFailures = @(
            @{
                RefreshPhase      = 'before the restore'
                RefreshBefore     = $true
                ExpectedErrorId   = 'ScriptMethodRuntimeException'
                FailedServerCalls = 0
            }
            @{
                RefreshPhase      = 'after the restore'
                RefreshBefore     = $false
                ExpectedErrorId   = 'RSDD0003'
                FailedServerCalls = 1
            }
        )
    }

    Context 'When the Databases collection cannot refresh <RefreshPhase>' -ForEach $refreshFailures {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales'))
            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }

            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockFirstServer.Databases.Add($mockFirstDatabase)
            $mockNextDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales')
            $mockNextServer.Databases.Add($mockNextDatabase)
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            $mockRestoreParameters = @{
                Name            = 'Sales'
                BackupFile      = 'Sales.bak'
                Refresh         = $RefreshBefore
                Force           = $true
                PassThru        = $true
                ReplaceDatabase = $true
            }

            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestoreServers = [System.Collections.Generic.List[object]]::new()
            Add-Member -InputObject $mockRestore -MemberType ScriptMethod -Name SqlRestore -Force -Value {
                param ($mockTargetServer)

                $mockRestoreServers.Add($mockTargetServer)
            }

            Mock -CommandName New-Object -MockWith {
                & (Get-Command -Name New-Object -CommandType Cmdlet) @PesterBoundParameters
            }

            Mock -CommandName New-Object -MockWith {
                $mockRestore
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].FullyQualifiedErrorId | Should-Be "$ExpectedErrorId,Restore-SqlDscDatabase"
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockNextDatabase
            $mockRestoreServers.Count | Should-Be ($FailedServerCalls + 2)
            $mockRestoreServers[0] | Should-BeSame $mockFirstServer

            if ($FailedServerCalls -eq 1)
            {
                $mockRestoreServers[1] | Should-BeSame $mockServer
            }

            $mockRestoreServers[-1] | Should-BeSame $mockNextServer
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Restore-SqlDscDatabase @mockRestoreParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.FullyQualifiedErrorId | Should-Be "$ExpectedErrorId,Restore-SqlDscDatabase"
            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockRestoreServers.Count | Should-Be ($FailedServerCalls + 1)
            $mockRestoreServers[0] | Should-BeSame $mockFirstServer

            if ($FailedServerCalls -eq 1)
            {
                $mockRestoreServers[1] | Should-BeSame $mockServer
            }
        }
    }

    Context 'When restoring a database that already exists without ReplaceDatabase' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'TestDatabase' = $mockDatabaseObject
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should not throw error when database already exists and RestoreType is Differential' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -BackupFile 'C:\Backups\Test_Diff.bak' -RestoreType 'Differential' -Force

            $result | Should-BeFalsy
        }

        It 'Should not throw error when database already exists and RestoreType is Log' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -BackupFile 'C:\Backups\Test.trn' -RestoreType 'Log' -Force

            $result | Should-BeFalsy
        }

        It 'Should not throw error when database already exists and RestoreType is Files' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -BackupFile 'C:\Backups\Test.bak' -RestoreType 'Files' -Force

            $result | Should-BeFalsy
        }
    }

    BeforeDiscovery {
        $invalidRestoreOptions = @(
            @{
                RestoreType  = 'Full'
                Option       = 'ToPointInTime'
                Value        = '2024-01-15T14:30:00'
                RequiredName = $null
            }
            @{
                RestoreType  = 'Differential'
                Option       = 'StopAtMarkName'
                Value        = 'MyMark'
                RequiredName = $null
            }
            @{
                RestoreType  = 'Files'
                Option       = 'StopBeforeMarkName'
                Value        = 'MyMark'
                RequiredName = $null
            }
            @{
                RestoreType  = 'Full'
                Option       = 'StopAtMarkAfterDate'
                Value        = '2024-01-15T14:30:00'
                RequiredName = $null
            }
            @{
                RestoreType  = 'Differential'
                Option       = 'StopBeforeMarkAfterDate'
                Value        = '2024-01-15T14:30:00'
                RequiredName = $null
            }
            @{
                RestoreType  = 'Log'
                Option       = 'StopAtMarkAfterDate'
                Value        = '2024-01-15T14:30:00'
                RequiredName = 'StopAtMarkName'
            }
            @{
                RestoreType  = 'Log'
                Option       = 'StopBeforeMarkAfterDate'
                Value        = '2024-01-15T14:30:00'
                RequiredName = 'StopBeforeMarkName'
            }
        )
    }

    Context 'When <Option> is invalid for a <RestoreType> restore request' -ForEach $invalidRestoreOptions {
        BeforeAll {
            $restoreParameters = @{
                ServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                Name         = 'Sales'
                BackupFile   = 'Sales.backup'
                RestoreType  = $RestoreType
                Force        = $true
                PassThru     = $true
            }
            $restoreParameters[$Option] = $Value

            $commonMessages = InModuleScope -ScriptBlock {
                & (Get-Command -Name Assert-BoundParameter).Module { $script:localizedData }
            }

            if ($RequiredName)
            {
                $expectedErrorId = 'ARCP0001'
                $expectedMessage = $commonMessages.RequiredCommandParameter_SpecificParametersMustAllBeSetWhenParameterExist -f $RequiredName, $Option
            }
            else
            {
                $expectedErrorId = 'Parameters'
                $expectedMessage = $commonMessages.Assert_BoundParameter_NotAllowedParameterWasSet -f $Option
            }

            Mock -CommandName New-Object -MockWith {
                [Microsoft.SqlServer.Management.Smo.Restore]::new()
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should report the argument error without returning a database with ErrorAction Stop' {
            $mockRestoreOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Restore-SqlDscDatabase @restoreParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockRestoreOutput.Add($_) }
            } | Should-Throw

            $mockError.FullyQualifiedErrorId | Should-Be "$expectedErrorId,Restore-SqlDscDatabase"
            $mockError.Exception.Message | Should-BeLikeString ('*{0}*' -f $expectedMessage)
            $mockRestoreOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }
    }

    Context 'When Standby is specified' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $restoreParameters = @{
                ServerObject = $mockServer
                Name         = 'Sales'
                BackupFile   = 'Sales.bak'
                Standby      = 'C:\Standby\undo.ldf'
                Force        = $true
            }

            Mock -CommandName New-Object -MockWith {
                & (Get-Command -Name New-Object -CommandType Cmdlet) @PesterBoundParameters
            }

            Mock -CommandName New-Object -MockWith {
                return $mockRestore
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should report the conflict as an argument error and skip restore' {
            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestoreOutput = [System.Collections.Generic.List[object]]::new()
            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Restore_SqlDscDatabase_StandbyConflict
            }

            $mockError = {
                Restore-SqlDscDatabase @restoreParameters -NoRecovery -Refresh -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockRestoreOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.ArgumentException])

            $mockError.FullyQualifiedErrorId | Should-Be 'RSDD0006,Restore-SqlDscDatabase'
            $mockError.CategoryInfo.Category | Should-Be 'InvalidArgument'
            $mockError.TargetObject | Should-BeString -CaseSensitive $restoreParameters.Standby
            $mockError.Exception.ParamName | Should-Be 'Standby'
            $mockError.Exception.Message | Should-BeLikeString "$expectedMessage*"
            $mockRestoreOutput.Count | Should-Be 0

            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
            $mockServer.Databases.RefreshCalls | Should-Be 0
            $mockRestore.MockSqlRestoreCalled | Should-Be 0
        }

        It 'Should restore with Standby and leave the database unrecovered' {
            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()

            $restoreOutput = @(Restore-SqlDscDatabase @restoreParameters -ErrorAction 'Stop')

            $restoreOutput.Count | Should-Be 0
            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
            $mockRestore.StandbyFile | Should-BeString -CaseSensitive $restoreParameters.Standby
            $mockRestore.NoRecovery | Should-BeTrue
            $mockRestore.MockSqlRestoreCalled | Should-Be 1
        }
    }

    Context 'When performing successful restores' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should perform full restore successfully' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -Force

            $result | Should-BeFalsy
        }

        It 'Should perform differential restore successfully' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase_Diff.bak' -RestoreType 'Differential' -Force

            $result | Should-BeFalsy
        }

        It 'Should perform log restore successfully' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.trn' -RestoreType 'Log' -Force

            $result | Should-BeFalsy
        }

        It 'Should perform files restore successfully' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -RestoreType 'Files' -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with NoRecovery option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -NoRecovery -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with ReplaceDatabase option' {
            # Add existing database for this test
            $mockServerWithDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerWithDb | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $existingDb = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $existingDb | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'ExistingDatabase' -Force
            $mockServerWithDb | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'ExistingDatabase' = $existingDb
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force

            $result = Restore-SqlDscDatabase -ServerObject $mockServerWithDb -Name 'ExistingDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -ReplaceDatabase -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with Checksum option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -Checksum -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with RestrictedUser option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -RestrictedUser -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with KeepReplication option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -KeepReplication -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with FileNumber option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -FileNumber 2 -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with point-in-time recovery' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.trn' -RestoreType 'Log' -ToPointInTime (Get-Date '2024-01-15T14:30:00') -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with StopAtMarkName option' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.trn' -RestoreType 'Log' -StopAtMarkName 'MyMark' -Force

            $result | Should-BeFalsy
        }

        It 'Should perform restore with performance options' {
            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -BlockSize 65536 -BufferCount 10 -MaxTransferSize 4194304 -Force

            $result | Should-BeFalsy
        }
    }

    Context 'When using RelocateFile parameter' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should perform restore with RelocateFile objects' {
            $relocateFiles = @(
                [Microsoft.SqlServer.Management.Smo.RelocateFile]::new('MyDatabase', 'D:\SQLData\MyDatabase.mdf')
                [Microsoft.SqlServer.Management.Smo.RelocateFile]::new('MyDatabase_log', 'L:\SQLLogs\MyDatabase_log.ldf')
            )

            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'NewDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -RelocateFile $relocateFiles -Force

            $result | Should-BeFalsy
        }
    }

    Context 'When restoring using ServerObject and Name with Refresh' {
        BeforeAll {
            $script:refreshCalled = $false

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{} | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:refreshCalled = $true
                } -PassThru -Force
            } -Force
        }

        It 'Should call Refresh when -Refresh parameter is specified' {
            $script:refreshCalled = $false

            $result = Restore-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -BackupFile 'C:\Backups\TestDatabase.bak' -Refresh -Force

            $result | Should-BeFalsy
            $script:refreshCalled | Should-BeTrue
        }
    }

    Context 'When using DatabaseObject parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'ExistingDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force

            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                return @{
                    'ExistingDatabase' = $mockDatabaseObject
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should perform restore using database object with ReplaceDatabase' {
            $result = Restore-SqlDscDatabase -DatabaseObject $mockDatabaseObject -BackupFile 'C:\Backups\TestDatabase.bak' -ReplaceDatabase -Force

            $result | Should-BeFalsy
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Restore-SqlDscDatabase').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Restore-SqlDscDatabase'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -BackupFile <string> [-RestoreType <string>] [-NoRecovery] [-Standby <string>] [-ReplaceDatabase] [-RelocateFile <RelocateFile[]>] [-Checksum] [-RestrictedUser] [-KeepReplication] [-FileNumber <int>] [-ToPointInTime <datetime>] [-StopAtMarkName <string>] [-StopAtMarkAfterDate <datetime>] [-StopBeforeMarkName <string>] [-StopBeforeMarkAfterDate <datetime>] [-BlockSize <int>] [-BufferCount <int>] [-MaxTransferSize <int>] [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Restore-SqlDscDatabase'
                MockParameterSetName   = 'DatabaseObject'
                MockExpectedParameters = '-DatabaseObject <Database> -BackupFile <string> [-RestoreType <string>] [-NoRecovery] [-Standby <string>] [-ReplaceDatabase] [-RelocateFile <RelocateFile[]>] [-Checksum] [-RestrictedUser] [-KeepReplication] [-FileNumber <int>] [-ToPointInTime <datetime>] [-StopAtMarkName <string>] [-StopAtMarkAfterDate <datetime>] [-StopBeforeMarkName <string>] [-StopBeforeMarkAfterDate <datetime>] [-BlockSize <int>] [-BufferCount <int>] [-MaxTransferSize <int>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use ServerObject as the default parameter set' {
            (Get-Command -Name 'Restore-SqlDscDatabase').DefaultParameterSet | Should-Be 'ServerObject'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Restore-SqlDscDatabase'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Restore-SqlDscDatabase'
                MockParameterSetName           = 'DatabaseObject'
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Restore-SqlDscDatabase').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Restore-SqlDscDatabase'
                MockParameterName  = 'RestoreType'
                MockExpectedValues = @('Full', 'Differential', 'Log', 'Files')
            }
            @{
                MockCommandName    = 'Restore-SqlDscDatabase'
                MockParameterName  = 'BlockSize'
                MockExpectedValues = @('512', '1024', '2048', '4096', '8192', '16384', '32768', '65536')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Restore-SqlDscDatabase'
                MockParameterName = 'FileNumber'
                MockMinimum       = 1
                MockMaximum       = 2147483647
            }
            @{
                MockCommandName   = 'Restore-SqlDscDatabase'
                MockParameterName = 'BufferCount'
                MockMinimum       = 1
                MockMaximum       = 2147483647
            }
            @{
                MockCommandName   = 'Restore-SqlDscDatabase'
                MockParameterName = 'MaxTransferSize'
                MockMinimum       = 1
                MockMaximum       = 4194304
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Restore-SqlDscDatabase').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
