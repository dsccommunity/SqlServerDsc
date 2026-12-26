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

Describe 'SqlAgentMail\Get()' -Tag 'Get' {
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

Describe 'SqlAgentMail\Test()' -Tag 'Test' {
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

Describe 'SqlAgentMail\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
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
                $script:mockResource.Ensure = 'Absent'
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
                $script:mockResource.Ensure = 'Absent'

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()

                $script:mockServer.JobServer.AlterCount | Should-Be 0
            }
        }
    }
}
