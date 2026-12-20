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

        # Create test databases with filegroups
        $null = Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName 'master' -Query @"
CREATE DATABASE [$($script:testDatabaseName)]
GO
USE [$($script:testDatabaseName)]
GO
-- Create a secondary filegroup
ALTER DATABASE [$($script:testDatabaseName)]
ADD FILEGROUP [UserDataFileGroup]
GO
-- Add a file to the filegroup
ALTER DATABASE [$($script:testDatabaseName)]
ADD FILE (
    NAME = N'UserData1',
    FILENAME = N'$($script:dataPath)\$($script:testDatabaseName)_UserData1.ndf',
    SIZE = 5MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 5MB
) TO FILEGROUP [UserDataFileGroup]
GO
-- Create another filegroup
ALTER DATABASE [$($script:testDatabaseName)]
ADD FILEGROUP [SecondaryFileGroup]
GO
-- Add a file to the second filegroup
ALTER DATABASE [$($script:testDatabaseName)]
ADD FILE (
    NAME = N'SecondaryData1',
    FILENAME = N'$($script:dataPath)\$($script:testDatabaseName)_SecondaryData1.ndf',
    SIZE = 5MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 5MB
) TO FILEGROUP [SecondaryFileGroup]
GO
"@ -Force -ErrorAction 'Stop'

        # Create second test database
        $null = Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName 'master' -Query @"
CREATE DATABASE [$($script:testDatabaseNameForObject)]
GO
USE [$($script:testDatabaseNameForObject)]
GO
-- Create a secondary filegroup
ALTER DATABASE [$($script:testDatabaseNameForObject)]
ADD FILEGROUP [ObjectTestFileGroup]
GO
-- Add a file to the filegroup
ALTER DATABASE [$($script:testDatabaseNameForObject)]
ADD FILE (
    NAME = N'ObjectTest1',
    FILENAME = N'$($script:dataPath)\$($script:testDatabaseNameForObject)_ObjectTest1.ndf',
    SIZE = 5MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 5MB
) TO FILEGROUP [ObjectTestFileGroup]
GO
"@ -Force -ErrorAction 'Stop'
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

    Context 'When setting the row default by database name' {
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
                Refresh = $true
                ErrorAction = 'Stop'
            }
        }

        It 'Should switch from PRIMARY to UserDataFileGroup and return the updated filegroups' {
            $database = Get-SqlDscDatabase @getDatabaseParameters
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $database.FileGroups['UserDataFileGroup'].IsDefault | Should-BeFalse

            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'UserDataFileGroup' -PassThru

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Database])
            $result.Name | Should-Be $script:testDatabaseName
            $result.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['PRIMARY'].IsDefault | Should-BeFalse

            # Refresh the child objects so the check does not reuse the PassThru values.
            $updatedDatabase = Get-SqlDscDatabase @getDatabaseParameters
            $updatedDatabase.FileGroups.Refresh($true)
            $updatedDatabase.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['PRIMARY'].IsDefault | Should-BeFalse
        }

        It 'Should switch to SecondaryFileGroup without returning output' {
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
            $updatedDatabase.FileGroups.Refresh($true)
            $updatedDatabase.FileGroups[$originalName].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups[$targetName].IsDefault | Should-BeFalse
        }

        It 'Should reject a missing database' {
            $missingDatabase = $serverParameters.Clone()
            $missingDatabase.Name = 'NonExistentDatabase'

            { Set-SqlDscDatabaseDefaultFileGroup @missingDatabase -DefaultFileGroup 'UserDataFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'GSDD0001,*'
        }

        It 'Should reject a missing filegroup' {
            { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'NonExistentFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0010,*'
        }

        It 'Should reject a row filegroup as a FILESTREAM default' {
            { Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileStreamFileGroup 'UserDataFileGroup' } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
        }
    }

    Context 'When setting the row default with a database object' {
        BeforeAll {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -Refresh -ErrorAction 'Stop'
        }

        It 'Should set ObjectTestFileGroup as the default' {
            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $database -DefaultFileGroup 'ObjectTestFileGroup' -Force -ErrorAction 'Stop'

            $database.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeTrue
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeFalse
        }

        It 'Should restore PRIMARY through the pipeline' {
            $result = $database | Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'PRIMARY' -Force -PassThru -ErrorAction 'Stop'

            $result.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $result.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeFalse
        }
    }

    Context 'When comparing SMO database property reads under Windows impersonation' {
        BeforeAll {
            $connection = $script:serverObject.ConnectionContext
            $comparisonConnection = $connection.Copy()
            $comparisonConnection.NonPooledConnection = $true
            $comparisonServer = [Microsoft.SqlServer.Management.Smo.Server]::new($comparisonConnection)
            $comparisonConnection.Connect()
        }

        AfterAll {
            $comparisonConnection.Disconnect()
        }

        It 'Should read the row default on the non-pooled connection' {
            $databaseName = $script:testDatabaseName
            $childConnection = $connection.GetDatabaseConnection($databaseName, $false)
            $query = "SELECT name FROM [$databaseName].sys.filegroups WHERE type = 'FG' AND is_default = 1"
            $expected = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $query -ErrorAction 'Stop'
            $original = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $databaseName -Refresh -ErrorAction 'Stop'
            $comparison = Get-SqlDscDatabase -ServerObject $comparisonServer -Name $databaseName -Refresh -ErrorAction 'Stop'
            $version = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($original.GetType().Assembly.Location).FileVersion
            Write-Information -MessageData "SqlServer $((Get-Module -Name SqlServer).Version), SMO $version, SQL $($script:serverObject.Version)" -InformationAction Continue
            Write-Information -MessageData "ConnectAsUser on server=$($connection.ConnectAsUser), child=$($childConnection.ConnectAsUser), copy=$($comparisonConnection.ConnectAsUser)" -InformationAction Continue
            Write-Information -MessageData "DefaultFileGroup pooled='$($original.DefaultFileGroup)', non-pooled='$($comparison.DefaultFileGroup)', catalog='$expected'" -InformationAction Continue
            $comparison.DefaultFileGroup | Should-Be $expected
        }
    }

    Context 'When setting the FILESTREAM default' {
        BeforeAll {
            $script:fileStreamSupported = $script:serverObject.FilestreamLevel -gt 0

            if ($script:fileStreamSupported)
            {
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
                Refresh = $true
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
            $updatedDatabase.FileGroups.Refresh($true)
            $updatedDatabase.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue
            $updatedDatabase.FileGroups['InitialStreamGroup'].IsDefault | Should-BeFalse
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

            { Set-SqlDscDatabaseDefaultFileGroup @parameters } |
                Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
        }
    }
}
