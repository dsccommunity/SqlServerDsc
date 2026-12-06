[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Assert-SqlDscLogin' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:instanceName = 'DSCSQLTEST'
        $script:computerName = Get-ComputerName
    }

    Context 'When connecting to SQL Server instance' {
        BeforeAll {
            $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
            $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

            $script:sqlAdminCredential = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)

            $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:instanceName -Credential $script:sqlAdminCredential
        }

        AfterAll {
            Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject
        }

        Context 'When a login exists' {
            It 'Should not throw an error for sa login' {
                $null = Assert-SqlDscLogin -ServerObject $script:serverObject -Name 'sa' -ErrorAction 'Stop'
            }

            It 'Should not throw an error when using pipeline' {
                $null = $script:serverObject | Assert-SqlDscLogin -Name 'sa' -ErrorAction 'Stop'
            }

            It 'Should not throw an error for NT AUTHORITY\SYSTEM login' {
                $null = Assert-SqlDscLogin -ServerObject $script:serverObject -Name 'NT AUTHORITY\SYSTEM' -ErrorAction 'Stop'
            }

            It 'Should not throw an error for SqlAdmin login' {
                $null = Assert-SqlDscLogin -ServerObject $script:serverObject -Name ('{0}\SqlAdmin' -f $script:computerName) -ErrorAction 'Stop'
            }
        }

        Context 'When a login does not exist' {
            It 'Should throw a terminating error for non-existent login' {
                { Assert-SqlDscLogin -ServerObject $script:serverObject -Name 'NonExistentLogin123' } | Should-Throw -ExceptionMessage "*does not exist as a login*"
            }

            It 'Should throw an error with ObjectNotFound category' {
                try
                {
                    Assert-SqlDscLogin -ServerObject $script:serverObject -Name 'NonExistentLogin123'
                }
                catch
                {
                    $_.CategoryInfo.Category | Should-Be 'ObjectNotFound'
                }
            }
        }
    }
}
