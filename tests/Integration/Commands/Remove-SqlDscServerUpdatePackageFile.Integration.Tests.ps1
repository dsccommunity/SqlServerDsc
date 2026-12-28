[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscServerUpdatePackageFile' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'CommandsCu') {
    It 'Should preview and remove only the specified signed executable' {
        $fixture = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'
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
