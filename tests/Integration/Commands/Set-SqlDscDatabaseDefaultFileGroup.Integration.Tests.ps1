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

        $level = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query "SELECT SERVERPROPERTY('FilestreamEffectiveLevel')" -ErrorAction 'Stop'
        $script:fileStreamSupported = $level -gt 0

        if ($script:fileStreamSupported)
        {
            # Create two groups so that the test must change the default.
            $null = Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName 'master' -Query @"
CREATE DATABASE [$($script:testDatabaseNameForFileStream)]
GO
-- SQL Server 2022 RTM can return error 35221 for ADD FILE. CU1 fixes this.
-- Limit the workaround to this session and the affected build.
DECLARE @needsWorkaround bit = CASE WHEN CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
    AND CONVERT(int, SERVERPROPERTY('ProductBuild')) = 1000 THEN 1 ELSE 0 END

IF @needsWorkaround = 1 DBCC TRACEON (12324) WITH NO_INFOMSGS
BEGIN TRY
    ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
        ADD FILEGROUP [InitialStreamGroup] CONTAINS FILESTREAM
    ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
        ADD FILE (
            NAME = N'InitialStreamData',
            FILENAME = N'$($script:dataPath)\$($script:testDatabaseNameForFileStream)_InitialStreamData'
        ) TO FILEGROUP [InitialStreamGroup]
    ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
        ADD FILEGROUP [FileStreamFileGroup] CONTAINS FILESTREAM
    ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
        ADD FILE (
            NAME = N'FileStreamData1',
            FILENAME = N'$($script:dataPath)\$($script:testDatabaseNameForFileStream)_FileStreamData1'
        ) TO FILEGROUP [FileStreamFileGroup]
END TRY
BEGIN CATCH
    IF @needsWorkaround = 1 DBCC TRACEOFF (12324) WITH NO_INFOMSGS;
    THROW;
END CATCH
IF @needsWorkaround = 1 DBCC TRACEOFF (12324) WITH NO_INFOMSGS
GO
"@ -Force -ErrorAction 'Stop'
        }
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

            $rowQuery = "SELECT name FROM [$($script:testDatabaseName)].sys.filegroups WHERE type = 'FG' AND is_default = 1"
        }

        It 'Should switch from PRIMARY to UserDataFileGroup and return the updated filegroups' {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $database.FileGroups['UserDataFileGroup'].IsDefault | Should-BeFalse

            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'UserDataFileGroup' -PassThru

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Database])
            $result.Name | Should-Be $script:testDatabaseName
            $result.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['PRIMARY'].IsDefault | Should-BeFalse

            # Verify the write independently of SMO's property cache.
            $catalogName = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $rowQuery -ErrorAction 'Stop'
            $catalogName | Should-Be 'UserDataFileGroup'
        }

        It 'Should switch to SecondaryFileGroup without returning output' {
            $result = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'SecondaryFileGroup'

            $result | Should-BeNull
            $catalogName = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $rowQuery -ErrorAction 'Stop'
            $catalogName | Should-Be 'SecondaryFileGroup'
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
            $before = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $rowQuery -ErrorAction 'Stop'
            $null = Set-SqlDscDatabaseDefaultFileGroup @serverParameters -DefaultFileGroup 'PRIMARY' -WhatIf

            $after = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $rowQuery -ErrorAction 'Stop'
            $after | Should-Be $before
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

            $query = "SELECT name FROM [$($script:testDatabaseNameForFileStream)].sys.filegroups WHERE type = 'FD' AND is_default = 1"
            $initialName = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $query -ErrorAction 'Stop'
            $initialName | Should-Be 'InitialStreamGroup'

            $result = Set-SqlDscDatabaseDefaultFileGroup @parameters

            $result | Should-HaveType ([Microsoft.SqlServer.Management.Smo.Database])
            $result.Name | Should-Be $script:testDatabaseNameForFileStream
            $result.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue
            $result.FileGroups['InitialStreamGroup'].IsDefault | Should-BeFalse
            $result.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $catalogName = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $query -ErrorAction 'Stop'
            $catalogName | Should-Be 'FileStreamFileGroup'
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
