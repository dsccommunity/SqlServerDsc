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
    FILENAME = N'$($script:dataPath)\UserData1.ndf',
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
    FILENAME = N'$($script:dataPath)\SecondaryData1.ndf',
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
    FILENAME = N'$($script:dataPath)\ObjectTest1.ndf',
    SIZE = 5MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 5MB
) TO FILEGROUP [ObjectTestFileGroup]
GO
"@ -Force -ErrorAction 'Stop'

        $assembly = [Microsoft.SqlServer.Management.Smo.Database].Assembly
        $fileVersion = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($assembly.Location).FileVersion
        Write-Information -MessageData "SqlServer $((Get-Module -Name SqlServer).Version), SMO $fileVersion, SQL $($script:serverObject.Version)" -InformationAction Continue

        $script:readDefault = {
            param ($Database, $Type, $PropertyName)

            $query = "SELECT name FROM [$($Database.Name)].sys.filegroups WHERE is_default = 1 AND type = '$Type'"
            $catalogName = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query $query -ErrorAction 'Stop'
            $propertyValue = $Database.$PropertyName

            # PowerShell can hide an exception from a .NET property getter.
            if ($null -eq $propertyValue)
            {
                try
                {
                    $propertyValue = $Database.GetType().GetProperty($PropertyName).GetValue($Database)
                }
                catch
                {
                    Write-Information -MessageData "$PropertyName getter failed. $($_.Exception.GetBaseException().Message)" -InformationAction Continue
                }
            }

            Write-Information -MessageData "Database $($Database.Name), $PropertyName='$propertyValue', sys.filegroups ($Type)='$catalogName'" -InformationAction Continue
            $Database.FileGroups.Refresh($true)
            $group = $Database.FileGroups[$catalogName]
            $message = "Database $($Database.Name), $PropertyName='$propertyValue', sys.filegroups ($Type)='$catalogName', IsDefault=$($group.IsDefault), FileGroupType=$($group.FileGroupType)"
            Write-Information -MessageData $message -InformationAction Continue

            return $catalogName
        }

        $level = Invoke-SqlDscScalarQuery -ServerObject $script:serverObject -Query "SELECT SERVERPROPERTY('FilestreamEffectiveLevel')" -ErrorAction 'Stop'
        Write-Information -MessageData "FILESTREAM effective level $level" -InformationAction Continue
        $script:fileStreamSupported = $level -gt 0

        if ($script:fileStreamSupported)
        {
            # Create two groups so that the test must change the default.
            $null = Invoke-SqlDscQuery -ServerObject $script:serverObject -DatabaseName 'master' -Query @"
CREATE DATABASE [$($script:testDatabaseNameForFileStream)]
GO
ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
ADD FILEGROUP [InitialStreamGroup] CONTAINS FILESTREAM
GO
ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
ADD FILE (
    NAME = N'InitialStreamData',
    FILENAME = N'$($script:dataPath)\InitialStreamData'
) TO FILEGROUP [InitialStreamGroup]
GO
-- Create a FILESTREAM filegroup
ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
ADD FILEGROUP [FileStreamFileGroup] CONTAINS FILESTREAM
GO
-- Add a file to the FILESTREAM filegroup
ALTER DATABASE [$($script:testDatabaseNameForFileStream)]
ADD FILE (
    NAME = N'FileStreamData1',
    FILENAME = N'$($script:dataPath)\FileStreamData1'
) TO FILEGROUP [FileStreamFileGroup]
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

        foreach ($dbName in $testDatabasesToRemove)
        {
            $existingDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $dbName -ErrorAction 'SilentlyContinue'

            if ($existingDb)
            {
                $null = Remove-SqlDscDatabase -DatabaseObject $existingDb -Force -ErrorAction 'Stop'
            }
        }

        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject -Force -ErrorAction 'Stop'
    }

    Context 'When setting default filegroup using ServerObject parameter set' {
        It 'Should set default filegroup to UserDataFileGroup successfully' {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $initialName = & $script:readDefault $database 'FG' 'DefaultFileGroup'
            $initialName | Should-Be 'PRIMARY'

            $resultDb = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup 'UserDataFileGroup' -Force -PassThru -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $resultDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'UserDataFileGroup'
            $resultDb.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'UserDataFileGroup'
            $updatedDb.FileGroups['UserDataFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should set default filegroup to SecondaryFileGroup successfully' {
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup 'SecondaryFileGroup' -Force -ErrorAction 'Stop'

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'SecondaryFileGroup'
            $updatedDb.FileGroups['SecondaryFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should be idempotent if default filegroup is already set' {
            $fileGroupName = 'UserDataFileGroup'

            # Set default filegroup
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup $fileGroupName -Force -ErrorAction 'Stop'

            # Set same default filegroup again - should not throw
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup $fileGroupName -Force -ErrorAction 'Stop'

            # Verify the value is still correct
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be $fileGroupName
            $updatedDb.FileGroups[$fileGroupName].IsDefault | Should-BeTrue
        }

        It 'Should throw error if trying to set default filegroup of non-existent database' {
            { Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name 'NonExistentDatabase' -DefaultFileGroup 'UserDataFileGroup' -Force -ErrorAction 'Stop' } |
                Should-Throw
        }

        It 'Should throw error if trying to set non-existent filegroup as default' {
            { Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup 'NonExistentFileGroup' -Force -ErrorAction 'Stop' } |
                Should-Throw
        }
    }

    Context 'When setting default filegroup using DatabaseObject parameter set' {
        It 'Should set default filegroup using database object' {
            $databaseObject = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -ErrorAction 'Stop'

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $databaseObject -DefaultFileGroup 'ObjectTestFileGroup' -Force -ErrorAction 'Stop'

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'ObjectTestFileGroup'
            $updatedDb.FileGroups['ObjectTestFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should support pipeline input with database object' {
            $databaseObject = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -ErrorAction 'Stop'

            $null = $databaseObject | Set-SqlDscDatabaseDefaultFileGroup -DefaultFileGroup 'PRIMARY' -Force -ErrorAction 'Stop'

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForObject -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'PRIMARY'
            $updatedDb.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
        }

        It 'Should revert default filegroup back to PRIMARY' {
            $databaseObject = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -ErrorAction 'Stop'

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $databaseObject -DefaultFileGroup 'PRIMARY' -Force -ErrorAction 'Stop'

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be 'PRIMARY'
            $updatedDb.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
        }
    }

    Context 'When using the Refresh parameter' {
        It 'Should refresh the database collection before setting default filegroup' {
            $fileGroupName = 'UserDataFileGroup'
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup $fileGroupName -Refresh -Force -ErrorAction 'Stop'

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be $fileGroupName
            $updatedDb.FileGroups[$fileGroupName].IsDefault | Should-BeTrue
        }
    }

    Context 'When using the PassThru parameter' {
        It 'Should return the database object if PassThru is specified' {
            $fileGroupName = 'SecondaryFileGroup'
            $result = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseName -DefaultFileGroup $fileGroupName -PassThru -Force -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be $script:testDatabaseName
            $catalogName = & $script:readDefault $result 'FG' 'DefaultFileGroup'
            $catalogName | Should-Be $fileGroupName
            $result.FileGroups[$fileGroupName].IsDefault | Should-BeTrue
        }
    }

    Context 'When SMO opens a database connection for the Windows user' {
        BeforeAll {
            $script:comparisonServer = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential -ErrorAction 'Stop'
        }

        AfterAll {
            Disconnect-SqlDscDatabaseEngine -ServerObject $script:comparisonServer -Force -ErrorAction 'Stop'
        }

        It 'Should read the row default on a non-pooled connection' {
            $connection = $script:serverObject.ConnectionContext
            $childConnection = $connection.GetDatabaseConnection($script:testDatabaseName, $false)
            $message = "ConnectAsUser on server=$($connection.ConnectAsUser), on database=$($childConnection.ConnectAsUser)"
            Write-Information -MessageData $message -InformationAction Continue

            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $database 'FG' 'DefaultFileGroup'

            # Compare the same database with the same credential and change only pooling.
            $script:comparisonServer.ConnectionContext.NonPooledConnection = $true
            $script:comparisonServer.ConnectionContext.Connect()
            $comparison = Get-SqlDscDatabase -ServerObject $script:comparisonServer -Name $script:testDatabaseName -Refresh -ErrorAction 'Stop'
            $message = "Non-pooled DefaultFileGroup='$($comparison.DefaultFileGroup)', expected '$catalogName'"
            Write-Information -MessageData $message -InformationAction Continue
            $comparison.DefaultFileGroup | Should-Be $catalogName
        }
    }

    Context 'When setting default FILESTREAM filegroup' {
        BeforeEach {
            if (-not $script:fileStreamSupported)
            {
                Set-ItResult -Skipped -Because 'The instance has FILESTREAM disabled.'
            }
        }

        It 'Should set default FILESTREAM filegroup successfully' {
            $database = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -Refresh -ErrorAction 'Stop'
            $initialName = & $script:readDefault $database 'FD' 'DefaultFileStreamFileGroup'
            $initialName | Should-Be 'InitialStreamGroup'

            $resultDb = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -DefaultFileStreamFileGroup 'FileStreamFileGroup' -Force -PassThru -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $resultDb 'FD' 'DefaultFileStreamFileGroup'
            $catalogName | Should-Be 'FileStreamFileGroup'
            $resultDb.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue

            # Verify the change
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FD' 'DefaultFileStreamFileGroup'
            $catalogName | Should-Be 'FileStreamFileGroup'
            $updatedDb.FileGroups['FileStreamFileGroup'].IsDefault | Should-BeTrue
        }

        It 'Should be idempotent if default FILESTREAM filegroup is already set' {
            $fileGroupName = 'FileStreamFileGroup'

            # Set default FILESTREAM filegroup
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -DefaultFileStreamFileGroup $fileGroupName -Force -ErrorAction 'Stop'

            # Set same default FILESTREAM filegroup again - should not throw
            $null = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -DefaultFileStreamFileGroup $fileGroupName -Force -ErrorAction 'Stop'

            # Verify the value is still correct
            $updatedDb = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -Refresh -ErrorAction 'Stop'
            $catalogName = & $script:readDefault $updatedDb 'FD' 'DefaultFileStreamFileGroup'
            $catalogName | Should-Be $fileGroupName
            $updatedDb.FileGroups[$fileGroupName].IsDefault | Should-BeTrue
        }

        It 'Should return the database object if PassThru is specified for FILESTREAM filegroup' {
            $fileGroupName = 'FileStreamFileGroup'
            $result = Set-SqlDscDatabaseDefaultFileGroup -ServerObject $script:serverObject -Name $script:testDatabaseNameForFileStream -DefaultFileStreamFileGroup $fileGroupName -PassThru -Force -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
            $result.Name | Should-Be $script:testDatabaseNameForFileStream
            $catalogName = & $script:readDefault $result 'FD' 'DefaultFileStreamFileGroup'
            $catalogName | Should-Be $fileGroupName
            $result.FileGroups[$fileGroupName].IsDefault | Should-BeTrue
        }
    }
}
