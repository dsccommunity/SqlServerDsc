[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscServerUpdatePackageFile' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    }

    It 'Should preview and remove only the specified signed executable' {
        $fixture = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'
        $destination = Join-Path -Path $TestDrive -ChildPath 'approved-update.exe'
        $adjacent = Join-Path -Path $TestDrive -ChildPath 'manifest.txt'
        Copy-Item -LiteralPath $fixture.FullName -Destination $destination -ErrorAction 'Stop'
        Set-Content -LiteralPath $adjacent -Value 'keep this file' -ErrorAction 'Stop'

        Remove-SqlDscServerUpdatePackageFile -FilePath $destination -Force -WhatIf -ErrorAction 'Stop'
        Test-Path -LiteralPath $destination -PathType 'Leaf' | Should-BeTrue

        Remove-SqlDscServerUpdatePackageFile -FilePath $destination -Force -ErrorAction 'Stop'
        Test-Path -LiteralPath $destination | Should-BeFalse
        Get-Content -LiteralPath $adjacent | Should-Be 'keep this file'
        Test-Path -LiteralPath $fixture.FullName -PathType 'Leaf' | Should-BeTrue
    }
}
