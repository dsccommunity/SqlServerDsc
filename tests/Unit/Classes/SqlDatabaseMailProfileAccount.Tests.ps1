[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $script:mockResource = [SqlDatabaseMailProfileAccount] @{
            InstanceName = 'DSCSQLTEST'
            ProfileName    = 'Operations'
            AccountName    = 'Alerts'
            SequenceNumber = 1
        }

        $script:mockResource.SqlServerObject = $script:mockServer
        $script:mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($script:mockServer.Mail, 'Operations')
        $script:mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($script:mockServer.Mail, 'Alerts')
    }
}

Describe 'SqlDatabaseMailProfileAccount\Export()' -Tag 'Export' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            [PSCustomObject] @{ InstanceName = 'First' }
            [PSCustomObject] @{ InstanceName = 'Second' }
        }

        Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Sender')
            $mockAccount.Create()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Alerts')
            $mockProfile.Create()
            $mockProfile.AddAccount('Sender', 0)
            $mockOther = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Other')
            $mockOther.Create()
            $mockOther.AddAccount('Sender', 2)
            $mockServer
        }
    }

    Context 'When the filter requests absent objects' {
        It 'Should reject the filter' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfileAccount] @{ _exist = $false }
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_UnsupportedExportFilter -f '_exist', 'SqlDatabaseMailProfileAccount'

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfileAccount]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }

    Context 'When the export cannot read the target' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockServer.Mail.Profiles.MockRefreshException = 'Read failed'
                $mockServer
            }
        }

        It 'Should propagate the error instead of returning an empty export' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfileAccount]::Export() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }

    Context 'When no filter is supplied' {
        It 'Should enumerate all local Database Engine instances' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfileAccount]::Export()

                $mockResult.Count | Should-Be 4
                Should-BeCollection -Actual $mockResult.InstanceName -Expected @('First', 'First', 'Second', 'Second') -IgnoreOrder
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceType -contains 'DatabaseEngine'
            }
        }
    }

    Context 'When the filter specifies a server and instance' {
        It 'Should return only matching settings without connection or sign-in data' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfileAccount]::new()
                $mockFilter.ServerName = 'sql-host'
                $mockFilter.InstanceName = 'Finance'
                $mockFilter.Credential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())
                $mockFilter.ProfileName = 'Alerts'
                $mockFilter.AccountName = 'Sender'

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfileAccount]::Export($mockFilter)

                $mockResult.Count | Should-Be 1
                $mockResult[0]._exist | Should-BeTrue
                ($mockResult[0].PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                $mockResult[0].InstanceName | Should-Be 'Finance'
                $mockResult[0].ServerName | Should-Be 'sql-host'
                ($null -eq $mockResult[0].Credential) | Should-BeTrue
                $mockResult[0].SqlServerObject | Should-BeNull
                $mockResult[0].AccountName | Should-Be 'Sender'
                $mockResult[0].ProfileName | Should-Be 'Alerts'
                $mockResult[0].SequenceNumber | Should-Be 0
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerName -eq 'sql-host' -and $InstanceName -eq 'Finance' -and $Credential.UserName -eq 'private-login'
            }
        }
    }

    Context 'When the filter names only the shared account' {
        It 'Should include each profile and preserve its own sequence number' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfileAccount] @{
                    InstanceName = 'Finance'
                    AccountName  = 'Sender'
                }

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfileAccount]::Export($mockFilter)

                $mockResult.Count | Should-Be 2
                ($mockResult | Where-Object -Property ProfileName -EQ 'Alerts').SequenceNumber | Should-Be 0
                ($mockResult | Where-Object -Property ProfileName -EQ 'Other').SequenceNumber | Should-Be 2
            }
        }
    }

    Context 'When the filter matches no object' {
        It 'Should return an empty array' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfileAccount] @{
                    InstanceName = 'Finance'
                    AccountName  = 'Missing'
                }

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfileAccount]::Export($mockFilter)

                $mockResult.Count | Should-Be 0
            }
        }
    }
}

Describe 'SqlDatabaseMailProfileAccount\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the target exists and removal is requested' {
        It 'Should report the existing target and its keys' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockProfile.AddAccount('Alerts', 1)
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult._exist | Should-BeTrue
                $mockResult.InstanceName | Should-Be 'DSCSQLTEST'
                $mockResult.ProfileName | Should-Be 'Operations'
                $mockResult.AccountName | Should-Be 'Alerts'
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should report the current state without a write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult.InstanceName | Should-Be 'DSCSQLTEST'
                $mockResult.ProfileName | Should-Be 'Operations'
                $mockResult.AccountName | Should-Be 'Alerts'
                $mockResult._exist | Should-BeFalse
            }
        }
    }

    Context 'When the prerequisites exist but the association read fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscMailProfileAccount -MockWith { throw 'Read failed' }
        }

        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}

Describe 'SqlDatabaseMailProfileAccount\Test()' -Tag 'Test' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When removal is requested for an existing target' {
        It 'Should detect drift even if no other settings need to change' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockProfile.AddAccount('Alerts', 1)
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should detect drift' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When absence is requested and the object is missing' {
        It 'Should ignore settings that apply only to an existing object' {
            InModuleScope -ScriptBlock {
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
            }
        }
    }

    Context 'When the prerequisites exist but the association read fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscMailProfileAccount -MockWith { throw 'Read failed' }
        }

        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}

Describe 'SqlDatabaseMailProfileAccount\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the prerequisites exist but the association read fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscMailProfileAccount -MockWith { throw 'Read failed' }
        }

        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockProfile.RemoveAccountCount | Should-Be 0
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockProfile.AddAccountCount | Should-Be 0
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should apply all settings once and skip a second write' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockProfile.AddAccountCount | Should-Be 1
            }
        }
    }

    Context 'When only the sequence number changes' {
        BeforeAll {
            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                $ServerObject.Mail.Profiles[0].Accounts.Rows[0].SequenceNumber = 3
            }
        }

        It 'Should update the existing link once' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockProfile.AddAccount('Alerts', 1)
                $script:mockResource.SequenceNumber = 3

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockProfile.RemoveAccountCount | Should-Be 0
            }

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $Query -like '*@sequence_number=3'
            }
        }
    }

    Context 'When the sequence starts at zero' {
        It 'Should keep zero instead of using the creation default' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockResource.SequenceNumber = 0

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockProfile.Accounts.Rows[0].SequenceNumber | Should-Be 0
                $script:mockProfile.AddAccountCount | Should-Be 1
            }
        }
    }

    Context 'When removal is requested' {
        It 'Should remove only the managed object once' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockAccount.Create()
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource._exist = $false
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockProfile.RemoveAccountCount | Should-Be 1
                $script:mockAccount.DropCount | Should-Be 0
                $script:mockProfile.DropCount | Should-Be 0
            }
        }
    }

    Context 'When the profile is missing' {
        It 'Should refuse to write until the prerequisites exist' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockProfile.AddAccountCount | Should-Be 0

                $script:mockProfile.Create()
                $script:mockAccount.Create()
                $script:mockResource.Set()

                $script:mockProfile.AddAccountCount | Should-Be 1
            }
        }
    }

    Context 'When the account is missing' {
        It 'Should report the missing account and skip the link' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError

                $script:mockProfile.AddAccountCount | Should-Be 0
            }
        }
    }
}
