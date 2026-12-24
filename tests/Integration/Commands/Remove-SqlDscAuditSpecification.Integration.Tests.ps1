[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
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

    Context 'When removing an enabled specification' {
        It 'Should preserve the server audit' {
            Remove-SqlDscAuditSpecification @script:lookup -Force

            Test-SqlDscAuditSpecification @script:lookup | Should-BeFalse
            $audit = Get-SqlDscAudit -ServerObject $script:fixtureServer -Name $script:fixtureAuditName -Refresh -ErrorAction 'Stop'
            $audit.Name | Should-Be $script:fixtureAuditName
        }

        It 'Should accept repeated removal' {
            Remove-SqlDscAuditSpecification @script:lookup -Force

            Test-SqlDscAuditSpecification @script:lookup | Should-BeFalse
        }
    }
}
