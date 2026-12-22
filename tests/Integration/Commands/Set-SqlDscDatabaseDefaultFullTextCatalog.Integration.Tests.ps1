[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabaseDefaultFullTextCatalog' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $connectionParameters = @{
            InstanceName = 'DSCSQLTEST'
            Credential   = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
            ErrorAction  = 'Stop'
        }

        $script:serverObject = Connect-SqlDscDatabaseEngine @connectionParameters
        $script:reader = Connect-SqlDscDatabaseEngine @connectionParameters
        $script:databaseName = 'SqlDscTestSetFTCatalog_' + (Get-Random)
        $script:database = New-SqlDscDatabase -ServerObject $script:serverObject -Name $script:databaseName -Force -ErrorAction 'Stop'
        $script:database.ExecuteNonQuery('CREATE FULLTEXT CATALOG [CatalogOne]')
        $script:database.ExecuteNonQuery('CREATE FULLTEXT CATALOG [CatalogTwo]')

        $script:serverParameters = @{
            ServerObject = $script:serverObject
            Name         = $script:databaseName
            Force        = $true
            ErrorAction  = 'Stop'
        }

        # Read the stored default independently of the writer and its SMO cache.
        $script:readParameters = @{
            ServerObject = $script:reader
            Query        = "SELECT name FROM [$script:databaseName].sys.fulltext_catalogs WHERE is_default = 1"
            ErrorAction  = 'Stop'
        }
    }

    AfterAll {
        if ($script:reader)
        {
            Disconnect-SqlDscDatabaseEngine -ServerObject $script:reader -Force -ErrorAction 'Stop'
        }

        if ($script:database)
        {
            Remove-SqlDscDatabase -DatabaseObject $script:database -Force -ErrorAction 'Stop'
        }

        if ($script:serverObject)
        {
            Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject -Force -ErrorAction 'Stop'
        }
    }

    Context 'When using the server and database name' {
        Context 'When selecting the first default with Refresh and PassThru' {
            It 'Should select the first default and return the updated database' {
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne' -Refresh -PassThru
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $storedName | Should-Be 'CatalogOne'
                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Database'
                $result.Name | Should-Be $script:databaseName
                $result.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
                $result.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeFalse
            }
        }

        Context 'When another server object has cached the old default' {
            It 'Should expose the persisted default through a separate server object after refresh' {
                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne'
                $before = Get-SqlDscDatabase -ServerObject $script:reader -Name $script:databaseName -Refresh -ErrorAction 'Stop'
                $before.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
                $before.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeFalse

                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogTwo'
                $updated = Get-SqlDscDatabase -ServerObject $script:reader -Name $script:databaseName -Refresh -ErrorAction 'Stop'

                $updated.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeFalse
                $updated.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeTrue
            }
        }

        Context 'When changing the default without PassThru' {
            It 'Should update both cached flags on the same server without PassThru' {
                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne'
                $before = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:databaseName -ErrorAction 'Stop'
                $before.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
                $before.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeFalse

                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogTwo'
                $after = Get-SqlDscDatabase -ServerObject $script:serverObject -Name $script:databaseName -ErrorAction 'Stop'
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $result | Should-BeNull
                $storedName | Should-Be 'CatalogTwo'
                $after.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeFalse
                $after.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeTrue
            }
        }

        Context 'When the requested catalog is already the default' {
            It 'Should keep the same default on a repeated call' {
                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne'
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne' -PassThru
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $storedName | Should-Be 'CatalogOne'
                $result.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
            }
        }

        Context 'When WhatIf is specified' {
            It 'Should preserve the existing default with WhatIf' {
                $null = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogOne'
                $result = Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'CatalogTwo' -PassThru -WhatIf
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $result | Should-BeNull
                $storedName | Should-Be 'CatalogOne'
            }
        }

        Context 'When the database does not exist' {
            It 'Should reject a missing database' {
                $null = { Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $script:serverObject -Name 'MissingDatabase' -CatalogName 'CatalogOne' -Force -ErrorAction 'Stop' } |
                    Should-Throw
            }
        }

        Context 'When the catalog does not exist' {
            It 'Should reject a missing catalog' {
                $null = { Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'MissingCatalog' } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDF0005,*'
            }
        }

        Context 'When previewing a missing catalog' {
            It 'Should report the missing catalog with WhatIf' {
                $null = { Set-SqlDscDatabaseDefaultFullTextCatalog @serverParameters -CatalogName 'MissingCatalog' -WhatIf } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDF0005,*'
            }
        }
    }

    Context 'When using a database object' {
        Context 'When changing the default on the supplied database' {
            It 'Should change the default on the supplied object' {
                $script:database.SetDefaultFullTextCatalog('CatalogOne')

                $null = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $script:database -CatalogName 'CatalogTwo' -Force -ErrorAction 'Stop'
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $storedName | Should-Be 'CatalogTwo'
                $script:database.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeFalse
                $script:database.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeTrue
            }
        }

        Context 'When another connection changes the cached default' {
            It 'Should restore a cached default after another connection changes it' {
                $database = $script:database |
                    Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'CatalogOne' -PassThru -Force -ErrorAction 'Stop'
                $database.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
                $other = Get-SqlDscDatabase -ServerObject $script:reader -Name $script:databaseName -Refresh -ErrorAction 'Stop'
                $other.SetDefaultFullTextCatalog('CatalogTwo')
                $changedName = Invoke-SqlDscScalarQuery @readParameters
                $changedName | Should-Be 'CatalogTwo'

                $result = $database |
                    Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'CatalogOne' -PassThru -Force -ErrorAction 'Stop'
                $storedName = Invoke-SqlDscScalarQuery @readParameters

                $storedName | Should-Be 'CatalogOne'
                $result.FullTextCatalogs['CatalogOne'].IsDefault | Should-BeTrue
                $result.FullTextCatalogs['CatalogTwo'].IsDefault | Should-BeFalse
            }
        }
    }
}
