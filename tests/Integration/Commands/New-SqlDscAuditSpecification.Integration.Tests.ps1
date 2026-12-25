[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    Context 'When the audit is missing' {
        BeforeAll {
            . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
        }

        AfterAll {
            . $script:removeAuditFixture
        }

        It 'Should refuse to create a specification' {
            $null = { New-SqlDscAuditSpecification @script:lookup -AuditName "$($script:fixtureAuditName)_Missing" -ActionGroups FailedLoginGroup -Force } |
                Should-Throw

            Test-SqlDscAuditSpecification @script:lookup | Should-BeFalse
        }
    }

    Context 'When the audit exists' {
        BeforeAll {
            . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
        }

        AfterAll {
            . $script:removeAuditFixture
        }

        It 'Should create a disabled specification with both groups' {
            New-SqlDscAuditSpecification @script:lookup -AuditName $script:fixtureAuditName -ActionGroups $script:initialGroups -Force

            $result = Get-SqlDscAuditSpecification @script:lookup
            $result.Enabled | Should-BeFalse
            Should-BeCollection -Actual $result.ActionGroups -Expected $script:initialGroups -IgnoreOrder
        }
    }

    Context 'When the audit already has a specification' {
        BeforeAll {
            . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
            New-SqlDscAuditSpecification @script:lookup -AuditName $script:fixtureAuditName -ActionGroups $script:initialGroups -Force
        }

        AfterAll {
            . $script:removeAuditFixture
        }

        It 'Should reject a second specification for the same audit' {
            $parameters = @{
                ServerObject = $script:fixtureServer
                Name         = "$($script:fixtureName)_Other"
                AuditName    = $script:fixtureAuditName
                ActionGroups = 'AuditChangeGroup'
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $failure = { New-SqlDscAuditSpecification @parameters } | Should-Throw
            $failure.FullyQualifiedErrorId | Should-BeLikeString 'NSDAS0004*'
        }
    }
}
