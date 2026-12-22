[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabaseDefaultFileGroup' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'

        $mockSqlAdministratorUserName = 'SqlAdmin'
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential -ErrorAction 'Stop'

        # Test database names
        $script:testDatabaseName = 'SqlDscTestSetDefaultFG_' + (Get-Random)
        $script:testDatabaseNameForObject = 'SqlDscTestSetDefaultFGObj_' + (Get-Random)
        $script:testDatabaseNameForFileStream = 'SqlDscTestSetDefaultFSFG_' + (Get-Random)

        # Get the default data path dynamically
        $script:dataPath = $script:serverObject.Settings.DefaultFile

        if (-not $script:dataPath)
        {
            $script:dataPath = $script:serverObject.Information.MasterDBPath
        }

        $script:dataPath = $script:dataPath.TrimEnd('\')

        $primaryFileParameters = @{
            Name = 'PrimaryData'
            IsPrimaryFile = $true
            AsSpec = $true
            ErrorAction = 'Stop'
        }

        $secondaryFileParameters = @{
            Size = 5120
            Growth = 5120
            GrowthType = 'KB'
            AsSpec = $true
            ErrorAction = 'Stop'
        }

        $databaseParameters = @{
            ServerObject = $script:serverObject
            Force = $true
            ErrorAction = 'Stop'
        }

        $databaseName = $script:testDatabaseName
        $filePath = Join-Path -Path $script:dataPath -ChildPath $databaseName
        $primaryFile = New-SqlDscDataFile -FileName "$filePath.mdf" @primaryFileParameters
        $userFile = New-SqlDscDataFile -Name 'UserData1' -FileName "${filePath}_UserData1.ndf" @secondaryFileParameters
        $secondaryFile = New-SqlDscDataFile -Name 'SecondaryData1' -FileName "${filePath}_SecondaryData1.ndf" @secondaryFileParameters
        $fileGroups = @(
            New-SqlDscFileGroup -Name 'PRIMARY' -Files $primaryFile -AsSpec -ErrorAction 'Stop'
            New-SqlDscFileGroup -Name 'UserDataFileGroup' -Files $userFile -AsSpec -ErrorAction 'Stop'
            New-SqlDscFileGroup -Name 'SecondaryFileGroup' -Files $secondaryFile -AsSpec -ErrorAction 'Stop'
        )

        $null = New-SqlDscDatabase @databaseParameters -Name $databaseName -FileGroup $fileGroups

        $databaseName = $script:testDatabaseNameForObject
        $filePath = Join-Path -Path $script:dataPath -ChildPath $databaseName
        $primaryFile = New-SqlDscDataFile -FileName "$filePath.mdf" @primaryFileParameters
        $objectFile = New-SqlDscDataFile -Name 'ObjectTest1' -FileName "${filePath}_ObjectTest1.ndf" @secondaryFileParameters
        $fileGroups = @(
            New-SqlDscFileGroup -Name 'PRIMARY' -Files $primaryFile -AsSpec -ErrorAction 'Stop'
            New-SqlDscFileGroup -Name 'ObjectTestFileGroup' -Files $objectFile -AsSpec -ErrorAction 'Stop'
        )

        $null = New-SqlDscDatabase @databaseParameters -Name $databaseName -FileGroup $fileGroups
    }

    AfterAll {
        $testDatabasesToRemove = @(
            $script:testDatabaseName
            $script:testDatabaseNameForObject
            $script:testDatabaseNameForFileStream
        )

        $script:serverObject.Databases.Refresh()

        foreach ($dbName in $testDatabasesToRemove)
        {
            $existingDb = $script:serverObject.Databases[$dbName]

            if ($existingDb)
            {
                $null = Remove-SqlDscDatabase -DatabaseObject $existingDb -Force -ErrorAction 'Stop'
            }
        }

        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject -Force -ErrorAction 'Stop'
    }

    Context 'When setting default filegroup using ServerObject parameter set' {
        BeforeAll {
            $serverParameters = @{
                ServerObject = $script:serverObject
                Name = $script:testDatabaseName
                Force = $true
                ErrorAction = 'Stop'
            }

            $getDatabaseParameters = @{
                ServerObject = $script:serverObject
                Name = $script:testDatabaseName
                ErrorAction = 'Stop'
            }
        }

        It 'Should switch from PRIMARY to UserDataFileGroup and return the updated filegroups' {
            # Read the initial default from the database created in BeforeAll.
            $database = Get-SqlDscDatabase @getDatabaseParameters -Refresh
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $database.FileGroups['UserDataFileGroup'].IsDefault | Should-BeFalse

            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'UserDataFileGroup' -PassThru

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Database])
            $result.Name | Should-Be $script:testDatabaseName
            $result.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['PRIMARY'].IsDefault | Should-BeFalse

            $updatedDatabase = Get-SqlDscDatabase @getDatabaseParameters
            $updatedDatabase.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['PRIMARY'].IsDefault | Should-BeFalse
        }

        It 'Should expose the new default on the same server object without PassThru or Refresh' {
            # Read the target before the change so SMO caches its previous value.
            $database = Get-SqlDscDatabase @getDatabaseParameters -Refresh
            $database.FileGroups['SecondaryFileGroup'].IsDefault | Should-BeFalse

            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'SecondaryFileGroup'

            $result | Should-BeNull
            $updatedDatabase = Get-SqlDscDatabase @getDatabaseParameters
            $updatedDatabase.FileGroups['SecondaryFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['UserDataFileGroup'].IsDefault | Should-BeFalse
        }

        It 'Should retain the requested default on a second call' {
            $null = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'UserDataFileGroup'
            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'UserDataFileGroup' -PassThru

            $result.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should refresh the database collection before setting the default' {
            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'SecondaryFileGroup' -Refresh -PassThru

            $result.FileGroups['SecondaryFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should leave the database unchanged with WhatIf' {
            $database = Get-SqlDscDatabase @getDatabaseParameters
            $currentDefault = $database.FileGroups |
                Where-Object -FilterScript { $_.FileGroupType -eq 'RowsFileGroup' -and $_.IsDefault }
            $originalName = $currentDefault.Name
            $targetName = if ($originalName -eq 'PRIMARY')
            {
                'UserDataFileGroup'
            }
            else
            {
                'PRIMARY'
            }

            $null = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup $targetName -WhatIf

            $updatedDatabase = Get-SqlDscDatabase @getDatabaseParameters
            $updatedDatabase.FileGroups[$originalName].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups[$targetName].IsDefault | Should-BeFalse
        }

        It 'Should reject a missing database' {
            $missingDatabase = $serverParameters.Clone()
            $missingDatabase.Name = 'NonExistentDatabase'

            $null = { Set-SqlDscDatabaseDefaultFileGroup @missingDatabase -DefaultFileGroup 'UserDataFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'GSDD0001,*'
        }

        It 'Should reject a missing filegroup' {
            $null = { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'NonExistentFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0010,*'
        }

        It 'Should reject a row filegroup as a FILESTREAM default' {
            # Should-Throw returns an error record whose SMO filegroup would be serialized after SQL Server is uninstalled.
            $null = { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileStreamFileGroup 'UserDataFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
        }

        Context 'When previewing a missing filegroup' {
            It 'Should report the missing filegroup with WhatIf' {
                $null = { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'NonExistentFileGroup' -WhatIf } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDFG0010,*'
            }
        }

        Context 'When previewing a row filegroup as the FILESTREAM default' {
            It 'Should report the type mismatch with WhatIf' {
                $null = { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileStreamFileGroup 'UserDataFileGroup' -Refresh -WhatIf } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
            }
        }
    }

    Context 'When setting default filegroup using DatabaseObject parameter set' {
        BeforeAll {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -Refresh -ErrorAction 'Stop'
        }

        It 'Should set ObjectTestFileGroup as the default' {
            $database.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeFalse

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $database -DefaultFileGroup 'ObjectTestFileGroup' -Force -ErrorAction 'Stop'

            $database.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeTrue
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeFalse

            $updatedDatabase = $script:serverObject | Get-SqlDscDatabase -Name $database.Name -ErrorAction 'Stop'
            $updatedDatabase.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['PRIMARY'].IsDefault | Should-BeFalse
        }

        It 'Should restore PRIMARY through the pipeline' {
            $result = $database | Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'PRIMARY' -Force -PassThru -ErrorAction 'Stop'

            $result.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $result.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeFalse
        }
    }

    Context 'When setting the FILESTREAM default' {
        BeforeAll {
            $script:fileStreamSupported = $script:serverObject.FilestreamLevel -gt 0

            if ($script:fileStreamSupported)
            {
                # New-SqlDscFileGroup cannot specify CONTAINS FILESTREAM yet (issue #2541).
                # Create both groups with the database to avoid ADD FILE error 35221 on SQL Server 2022 RTM.
                $databaseName = $script:testDatabaseNameForFileStream
                $null = Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName 'master' -Query @"
CREATE DATABASE [$databaseName]
ON PRIMARY (
    NAME = N'RowData',
    FILENAME = N'$($script:dataPath)\${databaseName}_RowData.mdf'
),
FILEGROUP [InitialStreamGroup] CONTAINS FILESTREAM DEFAULT (
    NAME = N'InitialStreamData',
    FILENAME = N'$($script:dataPath)\${databaseName}_InitialStreamData'
),
FILEGROUP [FileStreamFileGroup] CONTAINS FILESTREAM (
    NAME = N'FileStreamData1',
    FILENAME = N'$($script:dataPath)\${databaseName}_FileStreamData1'
)
"@ -Force -ErrorAction 'Stop'

                # The earlier row tests populated the collection before this database existed.
                $script:serverObject.Databases.Refresh()
            }
        }

        BeforeEach {
            if (-not $script:fileStreamSupported)
            {
                Set-ItResult -Skipped -Because 'The instance has FILESTREAM disabled.'
            }
        }

        It 'Should switch FILESTREAM groups and keep the row default' {
            $parameters = @{
                ServerObject = $script:serverObject
                Name = $script:testDatabaseNameForFileStream
                DefaultFileStreamFileGroup = 'FileStreamFileGroup'
                Force = $true
                PassThru = $true
                ErrorAction = 'Stop'
            }

            $getDatabaseParameters = @{
                ServerObject = $script:serverObject
                Name = $script:testDatabaseNameForFileStream
                ErrorAction = 'Stop'
            }

            $database = Get-SqlDscDatabase @getDatabaseParameters
            $database.FileGroups['InitialStreamGroup'].IsDefault | Should-BeTrue
            $database.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeFalse

            $result = Set-SqlDscDatabaseDefaultFileGroup @parameters

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Database])
            $result.Name | Should-Be $script:testDatabaseNameForFileStream
            $result.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['InitialStreamGroup'].IsDefault | Should-BeFalse
            $result.FileGroups['PRIMARY'].IsDefault | Should-BeTrue

            $updatedDatabase = Get-SqlDscDatabase @getDatabaseParameters
            $updatedDatabase.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['InitialStreamGroup'].IsDefault | Should-BeFalse
            $updatedDatabase.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
        }

        It 'Should expose the FILESTREAM default on the same server object without PassThru or Refresh' {
            $databaseName = $script:testDatabaseNameForFileStream
            $database = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -ErrorAction 'Stop'
            $targetName = if ($database.FileGroups['InitialStreamGroup'].IsDefault)
            {
                'FileStreamFileGroup'
            }
            else
            {
                'InitialStreamGroup'
            }

            $database.FileGroups[$targetName].IsDefault | Should-BeFalse
            $parameters = @{
                ServerObject = $script:serverObject
                Name = $databaseName
                DefaultFileStreamFileGroup = $targetName
                Force = $true
                ErrorAction = 'Stop'
            }

            $result = Set-SqlDscDatabaseDefaultFileGroup @parameters

            $result | Should-BeNull
            $updatedDatabase = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -ErrorAction 'Stop'
            $updatedDatabase.FileGroups[$targetName].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
        }

        It 'Should retain the FILESTREAM default on a second call with a database object' {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -Refresh -ErrorAction 'Stop'
            $parameters = @{
                DatabaseObject = $database
                DefaultFileStreamFileGroup = 'InitialStreamGroup'
                Force = $true
                ErrorAction = 'Stop'
            }

            $null = Set-SqlDscDatabaseDefaultFileGroup @parameters
            $result = Set-SqlDscDatabaseDefaultFileGroup @parameters -PassThru

            $result.FileGroups['InitialStreamGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeFalse
        }

        It 'Should reject a FILESTREAM group as a row default' {
            $parameters = @{
                ServerObject = $script:serverObject
                Name = $script:testDatabaseNameForFileStream
                DefaultFileGroup = 'FileStreamFileGroup'
                Force = $true
                ErrorAction = 'Stop'
            }

            $null = { Set-SqlDscDatabaseDefaultFileGroup @parameters } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
        }
    }
}
