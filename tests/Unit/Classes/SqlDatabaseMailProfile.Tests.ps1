[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $script:mockResource = [SqlDatabaseMailProfile] @{
            InstanceName = 'DSCSQLTEST'
            ProfileName = 'Operations'
            PublicAccess = 'Public'
        }

        $script:mockResource.SqlServerObject = $script:mockServer
    }
}

Describe 'SqlDatabaseMailProfile\Get()' -Tag 'Get' {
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

Describe 'SqlDatabaseMailProfile\Test()' -Tag 'Test' {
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

Describe 'SqlDatabaseMailProfile\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the read fails' {
        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $script:mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
                $script:mockServer.Mail.Profiles.Count | Should-Be 0
            }
        }
    }

    Context 'When the desired object is absent' {
        It 'Should apply all settings once and skip a second write' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Set()

                $script:mockServer.Mail.Profiles[0].AddPrincipalCount | Should-Be 1
            }
        }
    }

    Context 'When the profile becomes private' {
        It 'Should update the description and remove the public grant once' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Description = 'Private alerts'
                $script:mockResource.PublicAccess = 'Private'
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockItem = $script:mockServer.Mail.Profiles[0]
                $mockItem.AlterCount | Should-Be 1
                $mockItem.RemovePrincipalCount | Should-Be 1
                $mockItem.Description | Should-Be 'Private alerts'
            }
        }
    }

    Context 'When removal is requested' {
        It 'Should remove only the managed object once' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $mockItem = $script:mockServer.Mail.Profiles[0]
                $script:mockResource.Ensure = 'Absent'
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockItem.DropCount | Should-Be 1
            }
        }
    }
}
