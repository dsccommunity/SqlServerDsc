[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $script:mockResource = [SqlDatabaseMailConfiguration] @{
            InstanceName = 'DSCSQLTEST'
            LoggingLevel = 'Verbose'
        }

        $script:mockResource.SqlServerObject = $script:mockServer
    }
}

Describe 'SqlDatabaseMailConfiguration\Export()' -Tag 'Export' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            [PSCustomObject] @{ InstanceName = 'First' }
            [PSCustomObject] @{ InstanceName = 'Second' }
        }

        Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Mail.ConfigurationValues[0].Value = '3'
            $mockServer
        }
    }

    Context 'When no filter is supplied' {
        It 'Should enumerate all local Database Engine instances' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailConfiguration]::Export()

                $mockResult.Count | Should-Be 2
                Should-BeCollection -Actual $mockResult.InstanceName -Expected @('First', 'Second') -IgnoreOrder
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceType -contains 'DatabaseEngine'
            }
        }
    }

    Context 'When the filter specifies a server and instance' {
        It 'Should return only matching settings without connection or sign-in data' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailConfiguration]::new()
                $mockFilter.ServerName = 'sql-host'
                $mockFilter.InstanceName = 'Finance'
                $mockFilter.Credential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailConfiguration]::Export($mockFilter)

                $mockResult.Count | Should-Be 1
                $mockResult[0].InstanceName | Should-Be 'Finance'
                $mockResult[0].ServerName | Should-Be 'sql-host'
                ($null -eq $mockResult[0].Credential) | Should-BeTrue
                $mockResult[0].SqlServerObject | Should-BeNull
                $mockResult[0].LoggingLevel | Should-Be 'Verbose'
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerName -eq 'sql-host' -and $InstanceName -eq 'Finance' -and $Credential.UserName -eq 'private-login'
            }
        }
    }

    Context 'When the filter includes a logging level' {
        It 'Should reject the setting before discovering or connecting to any instance' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailConfiguration] @{ LoggingLevel = 'Normal' }
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_UnsupportedExportFilter -f @(
                    'LoggingLevel', 'SqlDatabaseMailConfiguration'
                )

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailConfiguration]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }
}

Describe 'SqlDatabaseMailConfiguration\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the level differs' {
        It 'Should report the current state without a write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult.InstanceName | Should-Be 'DSCSQLTEST'
                $mockResult.LoggingLevel | Should-Be 'Extended'
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.ConfigurationValues.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}

Describe 'SqlDatabaseMailConfiguration\Test()' -Tag 'Test' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the level differs' {
        It 'Should detect drift' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.ConfigurationValues.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}

Describe 'SqlDatabaseMailConfiguration\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.ConfigurationValues.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.Mail.ConfigurationValues[0].AlterCount | Should-Be 0
            }
        }
    }

    Context 'When the level differs' {
        It 'Should apply all settings once and skip a second write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockServer.Mail.ConfigurationValues[0].AlterCount | Should-Be 1
            }
        }
    }
}
