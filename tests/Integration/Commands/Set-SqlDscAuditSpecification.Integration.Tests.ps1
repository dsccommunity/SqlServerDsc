[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeEach {
        . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
        $settings = @{
            AuditName    = $script:fixtureAuditName
            ActionGroups = $script:initialGroups
            Force        = $true
        }
    }

    AfterEach {
        . $script:removeAuditFixture
    }

    Context 'When only selected groups change' {
        BeforeEach {
            New-SqlDscAuditSpecification @script:lookup @settings -Enabled $true
        }

        It 'Should preserve unrelated groups during a partial change' {
            $changes = @{
                ActionGroupsInclude = 'SuccessfulLoginGroup'
                ActionGroupsExclude = 'FailedLoginGroup'
            }

            Set-SqlDscAuditSpecification @script:lookup @changes -Force

            $result = Get-SqlDscAuditSpecification @script:lookup
            $result.Enabled | Should-BeTrue
            Should-BeCollection -Actual $result.ActionGroups -Expected @('SuccessfulLoginGroup', 'BackupRestoreGroup') -IgnoreOrder
        }
    }

    Context 'When the entire group list changes' {
        BeforeEach {
            New-SqlDscAuditSpecification @script:lookup @settings -Enabled $true
        }

        It 'Should replace all groups and disable the specification' {
            Set-SqlDscAuditSpecification @script:lookup -ActionGroups AuditChangeGroup -Enabled $false -Force

            $result = Get-SqlDscAuditSpecification @script:lookup
            $result.Enabled | Should-BeFalse
            Should-BeCollection -Actual $result.ActionGroups -Expected @('AuditChangeGroup')
        }
    }

    Context 'When a disabled specification changes audits' {
        BeforeEach {
            New-SqlDscAuditSpecification @script:lookup @settings -Enabled $false

            $otherName = "$($script:fixtureAuditName)_Other"
            $otherAuditParameters = @{
                ServerObject = $script:fixtureServer
                Name         = $otherName
                LogType      = 'ApplicationLog'
                Force        = $true
                PassThru     = $true
                ErrorAction  = 'Stop'
            }

            $script:fixtureAudits += New-SqlDscAudit @otherAuditParameters
        }

        It 'Should rebind and enable the specification in one call' {
            Set-SqlDscAuditSpecification @script:lookup -AuditName $otherName -Enabled $true -Force

            $result = Get-SqlDscAuditSpecification @script:lookup
            $result.AuditName | Should-Be $otherName
            $result.Enabled | Should-BeTrue
        }
    }
}
