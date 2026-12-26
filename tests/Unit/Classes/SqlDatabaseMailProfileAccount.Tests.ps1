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

Describe 'SqlDatabaseMailProfileAccount\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the desired object is absent' {
        It 'Should report the current state without a write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult.InstanceName | Should-Be 'DSCSQLTEST'
                $mockResult.Ensure | Should-Be 'Absent'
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
                $script:mockResource.Ensure = 'Absent'

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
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
                $script:mockResource.Ensure = 'Absent'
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
