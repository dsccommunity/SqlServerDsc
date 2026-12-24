[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
        $settings = @{
            AuditName    = $script:fixtureAuditName
            ActionGroups = $script:initialGroups
            Enabled      = $true
            Force        = $true
        }

        New-SqlDscAuditSpecification @script:lookup @settings
    }

    AfterAll {
        . $script:removeAuditFixture
    }

    Context 'When a server has one matching name' {
        It 'Should report presence' {
            Test-SqlDscAuditSpecification @script:lookup | Should-BeTrue
        }

        It 'Should report absence for an unknown name' {
            $result = $script:fixtureServer | Test-SqlDscAuditSpecification -Name "$($script:fixtureName)_Missing" -ErrorAction 'Stop'

            $result | Should-BeFalse
        }
    }
}
