[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockInitialize = {
        $script:mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Finance')
        $script:mockResource = [SqlAuditSpecification] @{
            InstanceName = 'Accounting'
            ServerName   = 'Finance'
            Name         = 'Logins'
        }

        $script:mockResource.SqlServerObject = $script:mockServer
        $script:mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($script:mockServer, 'Logins')
        $script:mockItem.AuditName = 'History'
        $script:mockItem.Enabled = $true
        $script:mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('FailedLoginGroup'))
        $script:mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
        $script:mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($script:mockServer, 'History')
        $script:mockAudit.Guid = $script:mockItem.Guid
        $mockAudits = [System.Collections.Hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
        $mockAudits['History'] = $script:mockAudit
        $mockAudits | Add-Member -MemberType ScriptMethod -Name Refresh -Value { return }
        $script:mockServer | Add-Member -NotePropertyName Audits -NotePropertyValue $mockAudits
    }
}

Describe 'SqlAuditSpecification' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When no optional settings are supplied' {
        It 'Should manage presence and leave the enabled state and groups unspecified' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource._exist | Should-BeTrue
                $script:mockResource.Enabled | Should-BeNull
                $script:mockResource.ActionGroups | Should-BeNull
            }
        }
    }
}

Describe 'SqlAuditSpecification\Get()' -Tag 'Get' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the specification exists' {
        It 'Should return its audit, full membership and enabled state' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)

                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult.Name | Should-Be 'Logins'
                $mockResult.InstanceName | Should-Be 'Accounting'
                $mockResult.ServerName | Should-Be 'Finance'
                $mockResult._exist | Should-BeTrue
                $mockResult.AuditName | Should-Be 'History'
                $mockResult.Enabled | Should-BeTrue
                Should-BeCollection -Actual $mockResult.ActionGroups -Expected @('FailedLoginGroup', 'BackupRestoreGroup') -IgnoreOrder
            }
        }
    }

    Context 'When the requested audit and specification are absent' {
        It 'Should return absence with the requested key' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'Missing'

                Set-StrictMode -Version 1.0
                $mockResult = $script:mockResource.Get()

                $mockResult._exist | Should-BeFalse
                $mockResult.Name | Should-Be 'Logins'
            }
        }
    }

    Context 'When the specification lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))
            }
        }
    }

    Context 'When the audit lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'History'
                $script:mockServer.Audits | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value { throw 'Read failed' }

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))
            }
        }
    }
}

Describe 'SqlAuditSpecification\Test()' -Tag 'Test' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When the specification is absent' {
        It 'Should detect drift without creation arguments' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When removal is requested for an existing specification' {
        It 'Should detect drift without requiring a valid group list or audit' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource._exist = $false
                $script:mockResource.ActionGroups = @('UnknownGroup')

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the specification and audit are absent' {
        It 'Should accept desired absence and ignore unrelated settings' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'Missing'
                $script:mockResource._exist = $false
                $script:mockResource.Enabled = $true

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
            }
        }
    }

    Context 'When a requested audit is missing' {
        It 'Should report drift for an existing specification' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.AuditName = 'Missing'

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the desired groups have a different order and duplicates' {
        It 'Should compare membership as a set' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.ActionGroups = @('BackupRestoreGroup', 'FailedLoginGroup', 'FailedLoginGroup')

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
            }
        }
    }

    Context 'When the audit name resolves to the same identity' {
        It 'Should respect a case-insensitive lookup' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.AuditName = 'history'

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
            }
        }
    }

    Context 'When two audit names differ only by case on a case-sensitive server' {
        It 'Should detect different audit identities' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $mockAudits = [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal)
                $mockAudits['History'] = $script:mockAudit
                $mockOther = [Microsoft.SqlServer.Management.Smo.Audit]::new($script:mockServer, 'history')
                $mockOther.Guid = [System.Guid]::NewGuid()
                $mockAudits['history'] = $mockOther
                $mockAudits | Add-Member -MemberType ScriptMethod -Name Refresh -Value { return }
                $script:mockServer.Audits = $mockAudits
                $script:mockResource.AuditName = 'history'

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When an included group is missing or an excluded group exists' {
        It 'Should report drift' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.ActionGroupsInclude = @('SuccessfulLoginGroup')
                $script:mockResource.ActionGroupsExclude = @('FailedLoginGroup')

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    Context 'When the specification lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))
            }
        }
    }

    Context 'When the audit lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'History'
                $script:mockServer.Audits | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value { throw 'Read failed' }

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))
            }
        }
    }
}

Describe 'SqlAuditSpecification\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
    }

    Context 'When another resource creates the audit after Test' {
        It 'Should create and enable the specification once' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'History'
                $script:mockResource.ActionGroups = @('FailedLoginGroup')
                $script:mockResource.Enabled = $true
                $script:mockServer.Audits.Clear()

                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
                $script:mockServer.Audits['History'] = $script:mockAudit
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue
                $script:mockResource.Set()

                $mockCreated = $script:mockServer.ServerAuditSpecifications['Logins']
                $mockCreated.CreateCount | Should-Be 1
                $mockCreated.EnableCount | Should-Be 1
                $mockCreated.AddCount | Should-Be 1
            }
        }
    }

    Context 'When the inclusion list supplies the initial groups' {
        It 'Should create a disabled specification with just those groups' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'History'
                $script:mockResource.ActionGroupsInclude = @('FailedLoginGroup')
                $script:mockResource.ActionGroupsExclude = @('AuditChangeGroup')

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue
                $script:mockServer.ServerAuditSpecifications['Logins'].Enabled | Should-BeFalse
            }
        }
    }

    Context 'When the full list changes' {
        It 'Should replace membership and disable exactly once' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.ActionGroups = @('AuditChangeGroup')
                $script:mockResource.Enabled = $false

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue
                $script:mockResource.Set()

                $script:mockItem.AddCount | Should-Be 1
                $script:mockItem.RemoveCount | Should-Be 2
                $script:mockItem.DisableCount | Should-Be 1
                $script:mockItem.EnableCount | Should-Be 0
            }
        }
    }

    Context 'When only selected groups change' {
        It 'Should preserve all unrelated groups and avoid a second write' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.ActionGroupsInclude = @('SuccessfulLoginGroup')
                $script:mockResource.ActionGroupsExclude = @('FailedLoginGroup')

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue
                $script:mockResource.Set()

                Should-BeCollection -Actual $script:mockItem.Details.Action -Expected @('BackupRestoreGroup', 'SuccessfulLoginGroup') -IgnoreOrder
                $script:mockItem.AddCount | Should-Be 1
                $script:mockItem.RemoveCount | Should-Be 1
                $script:mockItem.DisableCount | Should-Be 1
                $script:mockItem.EnableCount | Should-Be 1
            }
        }
    }

    Context 'When removal is requested' {
        It 'Should drop only the specification once' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource._exist = $false
                $script:mockResource.AuditName = 'Missing'

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue
                $script:mockResource.Set()

                $script:mockItem.DropCount | Should-Be 1
                $script:mockServer.Audits.Count | Should-Be 1
            }
        }
    }

    Context 'When only Enabled is specified' {
        It 'Should leave the existing groups unchanged' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.Enabled = $false

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
                $script:mockResource.Test() | Should-BeTrue

                $script:mockItem.DisableCount | Should-Be 1
                $script:mockItem.RemoveCount | Should-Be 0
            }
        }
    }

    Context 'When the specification lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }

    Context 'When the audit lookup fails' {
        It 'Should propagate the read error' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'History'
                $script:mockServer.Audits | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value { throw 'Read failed' }

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ReadFailed -f 'Logins'))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }

    Context 'When only the audit binding differs' {
        It 'Should rebind without replacing the specification or changing membership' {
            InModuleScope -ScriptBlock {
                $script:mockItem.Guid = [System.Guid]::NewGuid()
                $script:mockItem.AuditName = 'Previous'
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.AuditName = 'History'

                Set-StrictMode -Version 1.0
                $script:mockResource.Set()

                $script:mockItem.AuditName | Should-Be 'History'
                $script:mockItem.AlterCount | Should-Be 1
                $script:mockItem.AddCount | Should-Be 0
                $script:mockItem.RemoveCount | Should-Be 0
                $script:mockItem.DropCount | Should-Be 0
                $script:mockItem.EnableCount | Should-Be 1
            }
        }
    }

    Context 'When an exclusion has an unknown name' {
        It 'Should reject the invalid group instead of reporting compliance' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource.ActionGroupsExclude = @('MissingGroup')
                $mockMessage = $script:mockResource.localizedData.InvalidGroup -f 'MissingGroup'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"

                $script:mockItem.DisableCount | Should-Be 0
            }
        }
    }

    Context 'When the write fails' {
        It 'Should surface the failure and restore event collection' {
            InModuleScope -ScriptBlock {
                $script:mockServer.ServerAuditSpecifications.Add($script:mockItem)
                $script:mockResource._exist = $false
                $script:mockItem.MockDropException = 'Drop failed'
                $mockMessage = $script:mockResource.localizedData.ChangeFailed -f 'Logins'

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"

                $script:mockItem.EnableCount | Should-Be 1
            }
        }
    }

    Context 'When creation arguments are missing' {
        It 'Should stop before creation' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.CreationRequirements))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }

    Context 'When the required audit is missing' {
        It 'Should stop before creation' {
            InModuleScope -ScriptBlock {
                $script:mockResource.AuditName = 'Missing'
                $script:mockResource.ActionGroups = @('FailedLoginGroup')

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.AuditMissing -f 'Missing'))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }

    Context 'When exact and partial lists are combined' {
        It 'Should stop before creation' {
            InModuleScope -ScriptBlock {
                $script:mockResource.ActionGroups = @('FailedLoginGroup')
                $script:mockResource.ActionGroupsInclude = @('BackupRestoreGroup')

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.ConflictingLists))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }

    Context 'When one group is included and excluded' {
        It 'Should stop before creation' {
            InModuleScope -ScriptBlock {
                $script:mockResource.ActionGroupsExclude = @('FailedLoginGroup')
                $script:mockResource.ActionGroupsInclude = @('FailedLoginGroup')

                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*{0}*' -f ($script:mockResource.localizedData.Overlap -f 'FailedLoginGroup'))

                $script:mockServer.ServerAuditSpecifications.Count | Should-Be 0
            }
        }
    }
}
