[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $script:mockResource = [SqlAgentMail] @{
            InstanceName = 'DSCSQLTEST'
            ProfileName = 'Operations'
        }

        $script:mockResource.SqlServerObject = $script:mockServer
        $script:mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($script:mockServer.Mail, 'Operations')
    }
}

Describe 'SqlAgentMail\Export()' -Tag 'Export' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            [PSCustomObject] @{ InstanceName = 'First' }
            [PSCustomObject] @{ InstanceName = 'Second' }
        }

        Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Alerts')
            $mockProfile.Create()
            $mockOther = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Other')
            $mockOther.Create()
            $mockServer.JobServer.AgentMailType = 'DatabaseMail'
            $mockServer.JobServer.DatabaseMailProfile = 'Alerts'
            $mockServer
        }
    }

    Context 'When the filter requests absent objects' {
        It 'Should reject the filter' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlAgentMail] @{ _exist = $false }
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_UnsupportedExportFilter -f '_exist', 'SqlAgentMail'

                Set-StrictMode -Version 1.0
                $null = { [SqlAgentMail]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }

    Context 'When SQL Server Agent has no active mail profile' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            }
        }

        It 'Should export no association' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlAgentMail]::Export()

                $mockResult.Count | Should-Be 0
            }
        }
    }

    Context 'When the export cannot read the target' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockServer.JobServer.MockRefreshException = 'Read failed'
                $mockServer
            }
        }

        It 'Should propagate the error instead of returning an empty export' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { [SqlAgentMail]::Export() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }

    Context 'When no filter is supplied' {
        It 'Should enumerate all local Database Engine instances' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlAgentMail]::Export()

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
                $mockFilter = [SqlAgentMail]::new()
                $mockFilter.ServerName = 'sql-host'
                $mockFilter.InstanceName = 'Finance'
                $mockFilter.Credential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())
                $mockFilter.ProfileName = 'Alerts'

                Set-StrictMode -Version 1.0
                $mockResult = [SqlAgentMail]::Export($mockFilter)

                $mockResult.Count | Should-Be 1
                $mockResult[0]._exist | Should-BeTrue
                ($mockResult[0].PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                $mockResult[0].InstanceName | Should-Be 'Finance'
                $mockResult[0].ServerName | Should-Be 'sql-host'
                ($null -eq $mockResult[0].Credential) | Should-BeTrue
                $mockResult[0].SqlServerObject | Should-BeNull
                $mockResult[0].ProfileName | Should-Be 'Alerts'
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerName -eq 'sql-host' -and $InstanceName -eq 'Finance' -and $Credential.UserName -eq 'private-login'
            }
        }
    }

    Context 'When the filter matches no active profile' {
        It 'Should return an empty array' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlAgentMail] @{
                    InstanceName = 'Finance'
                    ProfileName  = 'Other'
                }

                Set-StrictMode -Version 1.0
                $mockResult = [SqlAgentMail]::Export($mockFilter)

                $mockResult.Count | Should-Be 0
            }
        }
    }
}

Describe 'SqlAgentMail\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the target exists and removal is requested' {
        It 'Should report the existing target and its keys' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.AgentMailType = 'DatabaseMail'
                $script:mockServer.JobServer.DatabaseMailProfile = 'Operations'
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult._exist | Should-BeTrue
                $mockResult.InstanceName | Should-Be 'DSCSQLTEST'
                $mockResult.ProfileName | Should-Be 'Operations'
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
                $mockResult._exist | Should-BeFalse
            }
        }
    }

    Context 'When the prerequisites exist but the association read fails' {
        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.MockRefreshException = 'Read failed'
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

Describe 'SqlAgentMail\Test()' -Tag 'Test' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When removal is requested for an existing target' {
        It 'Should detect drift even if no other settings need to change' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.AgentMailType = 'DatabaseMail'
                $script:mockServer.JobServer.DatabaseMailProfile = 'Operations'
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
        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.MockRefreshException = 'Read failed'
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

Describe 'SqlAgentMail\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the prerequisites exist but the association read fails' {
        It 'Should stop without treating the association as absent' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.MockRefreshException = 'Read failed'
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.JobServer.AlterCount | Should-Be 0
            }
        }
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.JobServer.AlterCount | Should-Be 0
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should apply all settings once and skip a second write' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockServer.JobServer.AlterCount | Should-Be 1
            }
        }
    }

    Context 'When removal is requested' {
        It 'Should remove only the managed object once' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource._exist = $false
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockServer.JobServer.AlterCount | Should-Be 2
                $script:mockProfile.DropCount | Should-Be 0
            }
        }
    }

    Context 'When the profile is missing' {
        It 'Should refuse to write until the prerequisites exist' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.JobServer.AlterCount | Should-Be 0

                $script:mockProfile.Create()
                $script:mockResource.Set()

                $script:mockServer.JobServer.AlterCount | Should-Be 1
            }
        }
    }

    Context 'When another profile is active' {
        It 'Should leave the other association intact' {
            InModuleScope -ScriptBlock {
                $script:mockProfile.Create()
                $script:mockServer.JobServer.AgentMailType = 'DatabaseMail'
                $script:mockServer.JobServer.DatabaseMailProfile = 'Other'
                $script:mockResource._exist = $false

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()

                $script:mockServer.JobServer.AlterCount | Should-Be 0
            }
        }
    }
}
