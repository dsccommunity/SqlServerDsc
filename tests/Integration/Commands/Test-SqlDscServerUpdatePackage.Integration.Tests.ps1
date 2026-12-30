[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    }

    It 'Should verify the Microsoft signature and published SHA-256' {
        $fixture = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'

        Test-SqlDscServerUpdatePackage -FilePath $fixture.FullName -KB 'KB5022375' -UpdateType 'CumulativeUpdate' -Online -ErrorAction 'Stop' -WarningAction 'Stop' |
            Should-BeTrue
    }

    It 'Should reject a package with a different KB' {
        $fixture = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'

        Test-SqlDscServerUpdatePackage -FilePath $fixture.FullName -KB 'KB5038325' -ErrorAction 'Stop' | Should-BeFalse
    }
}
