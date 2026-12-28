[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'CommandsCu') {
    It 'Should identify SQL Server 2022 CU1 from a renamed file with no workbook' {
        $fixture = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'
        $destination = Join-Path -Path $TestDrive -ChildPath 'approved-package.exe'
        Copy-Item -LiteralPath $fixture.FullName -Destination $destination -ErrorAction 'Stop'

        $package = $destination | Get-SqlDscServerUpdatePackage -ErrorAction 'Stop'

        $package.KB | Should-Be 'KB5022375'
        $package.Version | Should-Be ([System.Version] '16.0.4003.1')
        $package.UpdateType | Should-Be 'CumulativeUpdate'
        $package.BaselineVersion | Should-Be ([System.Version] '16.0.1000.6')
        $package.FilePath | Should-Be $destination
    }
}
