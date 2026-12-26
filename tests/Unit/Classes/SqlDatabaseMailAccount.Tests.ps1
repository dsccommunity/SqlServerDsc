[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $script:mockResource = [SqlDatabaseMailAccount] @{
            InstanceName = 'DSCSQLTEST'
            AccountName    = 'Alerts'
            EmailAddress   = 'alerts@example.org'
            MailServerName = 'smtp.example.org'
            EnableSsl      = $true
            Authentication = 'Windows'
        }

        $script:mockResource.SqlServerObject = $script:mockServer
    }
}

Describe 'SqlDatabaseMailAccount\Get()' -Tag 'Get' {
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
                $script:mockServer.Mail.Accounts.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }

    Context 'When the account uses Basic authentication' {
        It 'Should return the identity without a credential' {
            InModuleScope -ScriptBlock {
                $script:mockResource.Authentication = 'Basic'
                $script:mockResource.SmtpCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $mockResult = $script:mockResource.Get()

                $mockResult.Authentication | Should-Be 'Basic'
                $mockResult.SmtpUserName | Should-Be 'sender'
                $mockResult.SmtpCredential | Should-BeNull
            }
        }
    }
}

Describe 'SqlDatabaseMailAccount\Test()' -Tag 'Test' {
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
                $script:mockServer.Mail.Accounts.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
}

Describe 'SqlDatabaseMailAccount\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Accounts.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.Mail.Accounts.Count | Should-Be 0
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should apply all settings once and skip a second write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockServer.Mail.Accounts[0].CreateCount | Should-Be 1
                $mockEndpoint = $script:mockServer.Mail.Accounts[0].MailServers[0]
                $mockEndpoint.EnableSsl | Should-BeTrue
                $mockEndpoint.UseDefaultCredentials | Should-BeTrue
                $mockEndpoint.SetPasswordCount | Should-Be 1
            }
        }
    }

    Context 'When removal is requested' {
        It 'Should remove only the managed object once' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $mockItem = $script:mockServer.Mail.Accounts[0]
                $script:mockResource.Ensure = 'Absent'
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockItem.DropCount | Should-Be 1
            }
        }
    }

    Context 'When only the SMTP password changes' {
        It 'Should leave rotation to the public command' {
            InModuleScope -ScriptBlock {
                $script:mockResource.Authentication = 'Basic'
                $script:mockResource.SmtpCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $mockPassword = ConvertTo-SecureString -String 'Changed' -AsPlainText -Force
                $script:mockResource.SmtpCredential = [PSCredential]::new('sender', $mockPassword)
                $script:mockResource.Set()

                $script:mockServer.Mail.Accounts[0].MailServers[0].SetAccountCount | Should-Be 1
            }
        }
    }

    Context 'When a sender change fails' {
        It 'Should skip the dependent SMTP update' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $mockItem = $script:mockServer.Mail.Accounts[0]
                $mockItem.MockAlterException = 'Alter failed'
                $script:mockResource.EmailAddress = 'new@example.org'
                $script:mockResource.TcpPort = 587

                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError

                $mockItem.AlterCount | Should-Be 1
                $mockItem.MailServers[0].AlterCount | Should-Be 0
            }
        }
    }

    Context 'When the user name changes case' {
        It 'Should update the SMTP identity exactly once' {
            InModuleScope -ScriptBlock {
                $script:mockResource.Authentication = 'Basic'
                $script:mockResource.SmtpCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.SmtpCredential = [PSCredential]::new('Sender', [System.Security.SecureString]::new())
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockEndpoint = $script:mockServer.Mail.Accounts[0].MailServers[0]
                $mockEndpoint.UserName | Should-BeString -CaseSensitive 'Sender'
                $mockEndpoint.SetAccountCount | Should-Be 2
            }
        }
    }

    Context 'When the sender and encryption change' {
        It 'Should preserve Basic credentials and enforce false' {
            InModuleScope -ScriptBlock {
                $script:mockResource.Authentication = 'Basic'
                $script:mockResource.SmtpCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.DisplayName = 'Changed'
                $script:mockResource.EnableSsl = $false
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockItem = $script:mockServer.Mail.Accounts[0]
                $mockItem.AlterCount | Should-Be 1
                $mockItem.MailServers[0].EnableSsl | Should-BeFalse
                $mockItem.MailServers[0].SetAccountCount | Should-Be 1
                $mockItem.MailServers[0].NoCredentialChange | Should-BeTrue
            }
        }
    }

    Context 'When the sender address is missing' {
        It 'Should reject the inputs before creation' {
            InModuleScope -ScriptBlock {
                $script:mockResource.EmailAddress = ''

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError

                $script:mockServer.Mail.Accounts.Count | Should-Be 0
            }
        }
    }

    BeforeDiscovery {
        $mockInvalidAuthentication = @(
            @{
                MockScenario         = 'Basic without a credential'
                MockAuthentication   = 'Basic'
                MockSupplyCredential = $false
            }
            @{
                MockScenario         = 'Windows with a credential'
                MockAuthentication   = 'Windows'
                MockSupplyCredential = $true
            }
            @{
                MockScenario         = 'Anonymous with a credential'
                MockAuthentication   = 'Anonymous'
                MockSupplyCredential = $true
            }
            @{
                MockScenario         = 'a credential without an authentication mode'
                MockAuthentication   = $null
                MockSupplyCredential = $true
            }
        )
    }

    Context 'When the SMTP credential does not match the authentication mode' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            }

            Mock -CommandName Get-SqlDscMailAccount
            Mock -CommandName New-SqlDscMailAccount
        }

        It 'Should reject <MockScenario> before accessing SQL Server' -ForEach $mockInvalidAuthentication {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockAccount = [SqlDatabaseMailAccount] @{
                    InstanceName   = 'DSCSQLTEST'
                    AccountName    = 'Alerts'
                    EmailAddress   = 'alerts@example.org'
                    MailServerName = 'smtp.example.org'
                }

                if ($MockAuthentication)
                {
                    $mockAccount.Authentication = $MockAuthentication
                }

                if ($MockSupplyCredential)
                {
                    $mockAccount.SmtpCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())
                }

                $mockMessage = [System.Management.Automation.WildcardPattern]::Escape(
                    $mockAccount.localizedData.InvalidAuthentication
                )

                Set-StrictMode -Version 1.0
                $null = { $mockAccount.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine -Scope It
            Should-NotInvoke -CommandName Get-SqlDscMailAccount -Scope It
            Should-NotInvoke -CommandName New-SqlDscMailAccount -Scope It
        }
    }
}
