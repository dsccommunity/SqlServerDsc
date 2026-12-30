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

Describe 'SqlDatabaseMailProfile\Export()' -Tag 'Export' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            [PSCustomObject] @{ InstanceName = 'First' }
            [PSCustomObject] @{ InstanceName = 'Second' }
        }

        Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Alerts')
            $mockProfile.Create()
            $mockProfile.Description = 'On call'
            $mockProfile.AddPrincipal('public', $true)
            $mockOther = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Other')
            $mockOther.Create()
            $mockServer
        }
    }

    Context 'When the filter requests absent objects' {
        It 'Should reject the filter' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{ _exist = $false }
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_UnsupportedExportFilter -f '_exist', 'SqlDatabaseMailProfile'

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfile]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }

    Context 'When the target node has no Database Engine instances' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
        }

        It 'Should return an empty array without connecting' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfile]::Export()

                $mockResult.Count | Should-Be 0
            }

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When instance discovery fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw 'Registry read failed'
            }
        }

        It 'Should propagate the discovery failure' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfile]::Export() } | Should-Throw -AllowNonTerminatingError
            }

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When a remote server has no instance filter' {
        It 'Should require the instance name before discovery or connection' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{ ServerName = 'remote.example.org' }

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfile]::Export($mockFilter) } |
                    Should-Throw -ExceptionMessage "*$($mockFilter.localizedData.SqlResourceBase_ExportInstanceRequired)*"
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When the second instance rejects the login' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -ParameterFilter { $InstanceName -eq 'Second' } -MockWith {
                throw 'Login failed for private-login'
            }
        }

        It 'Should stop without disclosing the login or returning a partial export' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile]::new()
                $mockExpected = $mockFilter.localizedData.SqlResourceBase_ExportFailed -f @(
                    'SqlDatabaseMailProfile', $mockFilter.ServerName, 'Second'
                )

                Set-StrictMode -Version 1.0
                $mockError = { [SqlDatabaseMailProfile]::Export($mockFilter) } | Should-Throw -AllowNonTerminatingError

                $mockError.Exception.Message.EndsWith($mockExpected) | Should-BeTrue
                $mockError.Exception.ToString().Contains('private-login') | Should-BeFalse
            }
        }
    }

    Context 'When a returned profile has no name' {
        BeforeAll {
            Mock -CommandName Get-SqlDscMailProfile -MockWith {
                [PSCustomObject] @{
                    Name         = $null
                    Description  = 'On call'
                    PublicAccess = 'Private'
                }
            }
        }

        It 'Should stop the export and identify the affected SQL Server instance' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{ InstanceName = 'Finance' }
                $mockExpected = $mockFilter.localizedData.SqlResourceBase_ExportFailed -f @(
                    'SqlDatabaseMailProfile', $mockFilter.ServerName, 'Finance'
                )

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfile]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockExpected*"
            }
        }
    }

    Context 'When a port is supplied without an instance name' {
        It 'Should reject the filter before discovery or connection' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{
                    Protocol = 'tcp'
                    Port     = 50200
                }

                Set-StrictMode -Version 1.0
                $null = { [SqlDatabaseMailProfile]::Export($mockFilter) } |
                    Should-Throw -ExceptionMessage "*$($mockFilter.localizedData.SqlResourceBase_ExportInstanceRequired)*"
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When only connection credentials and a protocol are supplied' {
        It 'Should use the protocol and credential for both connections and omit them from each result' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{
                    Protocol   = 'tcp'
                    Credential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())
                }

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfile]::Export($mockFilter)

                $mockResult.Count | Should-Be 4
                foreach ($mockItem in $mockResult)
                {
                    $mockItem.Protocol | Should-BeNull
                    ($null -eq $mockItem.Credential) | Should-BeTrue
                }
            }

            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 2 -Scope It -ParameterFilter {
                $Protocol -eq 'tcp' -and $Credential.UserName -eq 'private-login'
            }
        }
    }

    Context 'When no filter is supplied' {
        It 'Should enumerate all local Database Engine instances' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfile]::Export()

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
                $mockFilter = [SqlDatabaseMailProfile]::new()
                $mockFilter.ServerName = 'sql-host'
                $mockFilter.InstanceName = 'Finance'
                $mockFilter.Protocol = 'tcp'
                $mockFilter.Port = 50200
                $mockFilter.Credential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())
                $mockFilter.ProfileName = 'Alerts'

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfile]::Export($mockFilter)

                $mockResult.Count | Should-Be 1
                $mockResult[0].InstanceName | Should-Be 'Finance'
                $mockResult[0].ServerName | Should-Be 'sql-host'
                $mockResult[0].Protocol | Should-BeNull
                $mockResult[0].Port | Should-BeNull
                ($null -eq $mockResult[0].Credential) | Should-BeTrue
                $mockResult[0].SqlServerObject | Should-BeNull
                $mockResult[0].ProfileName | Should-Be 'Alerts'
                $mockResult[0]._exist | Should-BeTrue
                $mockResult[0].PublicAccess | Should-Be 'Default'
                $mockResult[0].Description | Should-Be 'On call'
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerName -eq 'sql-host' -and $InstanceName -eq 'Finance' -and
                    $Protocol -eq 'tcp' -and $Port -eq 50200 -and $Credential.UserName -eq 'private-login'
            }
        }
    }

    Context 'When the filter matches no object' {
        It 'Should return an empty array' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfile] @{
                    InstanceName = 'Finance'
                    ProfileName  = 'Missing'
                }

                Set-StrictMode -Version 1.0
                $mockResult = [SqlDatabaseMailProfile]::Export($mockFilter)

                $mockResult.Count | Should-Be 0
            }
        }
    }
}

Describe 'SqlDatabaseMailProfile\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the target exists and removal is requested' {
        It 'Should report the existing target and its keys' {
            InModuleScope -ScriptBlock {
                $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($script:mockServer.Mail, 'Operations')
                $mockProfile.Create()
                $mockProfile.AddPrincipal('public', $false)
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

    Context 'When removal is requested for an existing target' {
        It 'Should detect drift even if no other settings need to change' {
            InModuleScope -ScriptBlock {
                $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($script:mockServer.Mail, 'Operations')
                $mockProfile.Create()
                $mockProfile.AddPrincipal('public', $false)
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
                $script:mockResource._exist = $false
                $script:mockResource.Set()
                $script:mockResource.Set()

                $mockItem.DropCount | Should-Be 1
            }
        }
    }
}
