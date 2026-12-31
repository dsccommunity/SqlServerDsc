[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    It 'Should identify SQL Server 2022 CU1 from a renamed file with no workbook' {
        $fixturePath = Join-Path -Path $env:SQLSERVICING_FIXTURE_PATH -ChildPath 'SQLServer2022-KB5022375-x64.exe'
        if (-not (Test-Path -LiteralPath $fixturePath -PathType 'Leaf' -ErrorAction 'Stop'))
        {
            $null = Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath $fixturePath -Force -ErrorAction 'Stop'
        }

        $destination = Join-Path -Path $TestDrive -ChildPath 'approved-package.exe'
        Copy-Item -LiteralPath $fixturePath -Destination $destination -ErrorAction 'Stop'

        $package = $destination | Get-SqlDscServerUpdatePackage -ErrorAction 'Stop'

        $package.KB | Should-Be 'KB5022375'
        $package.Version | Should-Be ([System.Version] '16.0.4003.1')
        $package.UpdateType | Should-Be 'CumulativeUpdate'
        $package.BaselineVersion | Should-Be ([System.Version] '16.0.1000.6')
        $package.FilePath | Should-Be $destination
        Test-SqlDscServerUpdatePackage -FilePath $fixturePath -KB 'KB5022375' -Version '16.0.4003.1' -ErrorAction 'Stop' |
            Should-BeTrue
    }
}
