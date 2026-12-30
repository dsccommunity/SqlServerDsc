[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Find-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    It 'Should distinguish the GDR from the CU branch security release' {
        $releases = @(Find-SqlDscServerUpdatePackage -Online -Version '16.0' -ErrorAction 'Stop')
        $gdr = $releases | Where-Object -Property KB -EQ 'KB5042211'
        $cuSecurity = $releases | Where-Object -Property KB -EQ 'KB5042578'

        $gdr.UpdateType | Should-Be 'Gdr'
        $gdr.Version | Should-Be ([System.Version] '16.0.1125.1')
        $cuSecurity.UpdateType | Should-Be 'CumulativeUpdateGdr'
        $cuSecurity.Version | Should-Be ([System.Version] '16.0.4140.3')
    }

    It 'Should find the same CU in the offline package folder' {
        $fixturePath = Join-Path -Path $env:SQLSERVICING_FIXTURE_PATH -ChildPath 'SQLServer2022-KB5022375-x64.exe'
        if (-not (Test-Path -LiteralPath $fixturePath -PathType 'Leaf' -ErrorAction 'Stop'))
        {
            $null = Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath $fixturePath -Force -ErrorAction 'Stop'
        }

        $package = Find-SqlDscServerUpdatePackage -Path $env:SQLSERVICING_FIXTURE_PATH -KB 'KB5022375' -ErrorAction 'Stop'

        $package.Version | Should-Be ([System.Version] '16.0.4003.1')
        $package.UpdateType | Should-Be 'CumulativeUpdate'
        $package.Source | Should-Be 'File'
        Test-SqlDscServerUpdatePackage -FilePath $fixturePath -KB 'KB5022375' -Version '16.0.4003.1' -ErrorAction 'Stop' |
            Should-BeTrue
    }
}
