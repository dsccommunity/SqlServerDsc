[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscDatabase' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'
        $script:mockComputerName = Get-ComputerName

        $mockSqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential
    }

    AfterAll {
        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject
    }

    Context 'When getting all SQL Server databases' {
        It 'Should return an array of Database objects' {
            $result = Get-SqlDscDatabase -ServerObject $script:serverObject

            <#
                Casting to array to ensure we get the count on Windows PowerShell
                when there is only one database.
            #>
            @($result).Count | Should-BeGreaterThanOrEqual 1
            @($result)[0] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
        }

        It 'Should return system databases including master' {
            $result = Get-SqlDscDatabase -ServerObject $script:serverObject

            $result.Name | Should-ContainCollection 'master'
            $result.Name | Should-ContainCollection 'model'
            $result.Name | Should-ContainCollection 'msdb'
            $result.Name | Should-ContainCollection 'tempdb'
        }
    }

    Context 'When getting a specific SQL Server database' {
        It 'Should return the specified system database' {
            $result = Get-SqlDscDatabase -ServerObject $script:serverObject -Name 'master'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'master'
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
        }

        It 'Should throw an error for a missing database' {
            $null = { Get-SqlDscDatabase -ServerObject $script:serverObject -Name 'NonExistentDatabase' -ErrorAction 'Stop' } |
                Should-Throw
        }

        It 'Should return nothing for a missing database with SilentlyContinue' {
            $result = Get-SqlDscDatabase -ServerObject $script:serverObject -Name 'NonExistentDatabase' -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }
    }

    Context 'When using the Refresh parameter' {
        It 'Should refresh the database collection and return databases' {
            $result = Get-SqlDscDatabase -ServerObject $script:serverObject -Refresh

            @($result).Count | Should-BeGreaterThanOrEqual 1
            $result.Name | Should-ContainCollection 'master'
        }
    }

    Context 'When another server object changes the default full-text catalog' {
        BeforeAll {
            $writer = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential -ErrorAction 'Stop'
            $databaseName = 'SqlDscTestRefreshCatalog_' + (Get-Random)
            $writerDatabase = New-SqlDscDatabase -ServerObject $writer -Name $databaseName -Force -ErrorAction 'Stop'
            $writerDatabase.ExecuteNonQuery('CREATE FULLTEXT CATALOG [CatalogOne] AS DEFAULT')
            $writerDatabase.ExecuteNonQuery('CREATE FULLTEXT CATALOG [CatalogTwo]')
        }

        AfterAll {
            if ($writerDatabase)
            {
                $null = Remove-SqlDscDatabase -DatabaseObject $writerDatabase -Force -ErrorAction 'Stop'
            }

            if ($writer)
            {
                Disconnect-SqlDscDatabaseEngine -ServerObject $writer -Force -ErrorAction 'Stop'
            }
        }

        It 'Should refresh cached full-text catalog properties for all databases' {
            $database = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -Refresh -ErrorAction 'Stop'
            $database.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
            $database.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeFalse

            $writerDatabase.SetDefaultFullTextCatalog('CatalogTwo')

            $updated = Get-SqlDscDatabase -ServerObject $script:serverObject -Refresh -ErrorAction 'Stop' |
                Where-Object -Property 'Name' -EQ $databaseName
            $updated.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeFalse
            $updated.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeTrue
        }
    }

    Context 'When another server object changes the default filegroup' {
        BeforeAll {
            $writer = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential -ErrorAction 'Stop'
            $databaseName = 'SqlDscTestRefresh_' + (Get-Random)
            $dataPath = $writer.Settings.DefaultFile

            if (-not $dataPath)
            {
                $dataPath = $writer.Information.MasterDBPath
            }

            $primaryPath = Join-Path -Path $dataPath -ChildPath "$databaseName.mdf"
            $secondaryPath = Join-Path -Path $dataPath -ChildPath "$databaseName.ndf"
            $primary = New-SqlDscDataFile -Name 'PrimaryData' -FileName $primaryPath -IsPrimaryFile -AsSpec -ErrorAction 'Stop'
            $secondary = New-SqlDscDataFile -Name 'SecondaryData' -FileName $secondaryPath -AsSpec -ErrorAction 'Stop'
            $groups = @(
                New-SqlDscFileGroup -Name 'PRIMARY' -Files $primary -AsSpec -ErrorAction 'Stop'
                New-SqlDscFileGroup -Name 'Secondary' -Files $secondary -AsSpec -ErrorAction 'Stop'
            )

            $writerDatabase = New-SqlDscDatabase -ServerObject $writer -Name $databaseName -FileGroup $groups -Force -ErrorAction 'Stop'
        }

        AfterAll {
            if ($writerDatabase)
            {
                $null = Remove-SqlDscDatabase -DatabaseObject $writerDatabase -Force -ErrorAction 'Stop'
            }

            if ($writer)
            {
                Disconnect-SqlDscDatabaseEngine -ServerObject $writer -Force -ErrorAction 'Stop'
            }
        }

        It 'Should refresh cached filegroup properties for a named database' {
            $database = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -Refresh -ErrorAction 'Stop'
            $database.FileGroups['PRIMARY'].IsDefault | Should-BeTrue
            $database.FileGroups['Secondary'].IsDefault | Should-BeFalse

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $writerDatabase -DefaultFileGroup 'Secondary' -Force -ErrorAction 'Stop'

            $updated = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -Refresh -ErrorAction 'Stop'
            $updated.FileGroups['PRIMARY'].IsDefault | Should-BeFalse
            $updated.FileGroups['Secondary'].IsDefault | Should-BeTrue
        }

        It 'Should refresh cached filegroup properties for all databases' {
            $database = $script:serverObject | Get-SqlDscDatabase -Name $databaseName -Refresh -ErrorAction 'Stop'
            $previous = $database.FileGroups | Where-Object -Property 'IsDefault'
            $target = $database.FileGroups | Where-Object -Property 'IsDefault' -EQ $false

            $null = Set-SqlDscDatabaseDefaultFileGroup -DatabaseObject $writerDatabase -DefaultFileGroup $target.Name -Force -ErrorAction 'Stop'

            $updated = Get-SqlDscDatabase -ServerObject $script:serverObject -Refresh -ErrorAction 'Stop' |
                Where-Object -Property 'Name' -EQ $databaseName
            $updated.FileGroups[$previous.Name].IsDefault | Should-BeFalse
            $updated.FileGroups[$target.Name].IsDefault | Should-BeTrue
        }
    }
}
