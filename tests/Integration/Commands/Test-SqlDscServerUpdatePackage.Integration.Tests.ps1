[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'CommandsCu') {
    It 'Should verify the Microsoft signature and published SHA-256' {
        $fixture = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'

        Test-SqlDscServerUpdatePackage -FilePath $fixture.FullName -KB 'KB5022375' -UpdateType 'CumulativeUpdate' -Online -ErrorAction 'Stop' -WarningAction 'Stop' |
            Should-BeTrue
    }

    It 'Should reject a package with a different KB' {
        $fixture = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'

        Test-SqlDscServerUpdatePackage -FilePath $fixture.FullName -KB 'KB5038325' -ErrorAction 'Stop' | Should-BeFalse
    }
}
