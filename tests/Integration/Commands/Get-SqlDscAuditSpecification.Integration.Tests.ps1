[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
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

    Context 'When the specification exists' {
        It 'Should read the audit and all groups by name' {
            $result = Get-SqlDscAuditSpecification @script:lookup

            $result.Name | Should-Be $script:fixtureName
            $result.AuditName | Should-Be $script:fixtureAuditName
            $result.Enabled | Should-BeTrue
            Should-BeCollection -Actual $result.ActionGroups -Expected $script:initialGroups -IgnoreOrder
        }

        It 'Should list the specification on the server' {
            $results = @($script:fixtureServer | Get-SqlDscAuditSpecification -ErrorAction 'Stop')

            $results.Name | Should-ContainCollection $script:fixtureName
        }
    }

    Context 'When the name is missing' {
        It 'Should return no object' {
            $result = @($script:fixtureServer | Get-SqlDscAuditSpecification -Name "$($script:fixtureName)_Missing" -ErrorAction 'Stop')

            $result.Count | Should-Be 0
        }
    }
}
