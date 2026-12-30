[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    BeforeAll {
        $fixturePath = Join-Path -Path $env:SQLSERVICING_FIXTURE_PATH -ChildPath 'SQLServer2022-KB5022375-x64.exe'
        if (-not (Test-Path -LiteralPath $fixturePath -PathType 'Leaf' -ErrorAction 'Stop'))
        {
            $null = Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath $fixturePath -Force -ErrorAction 'Stop'
        }
    }

    It 'Should verify the Microsoft signature and published SHA-256' {
        $packageParameters = @{
            FilePath      = $fixturePath
            KB            = 'KB5022375'
            Version       = '16.0.4003.1'
            UpdateType    = 'CumulativeUpdate'
            Online        = $true
            ErrorAction   = 'Stop'
            WarningAction = 'Stop'
        }

        Test-SqlDscServerUpdatePackage @packageParameters | Should-BeTrue
    }

    It 'Should reject a package with a different KB' {
        Test-SqlDscServerUpdatePackage -FilePath $fixturePath -KB 'KB5022375' -Version '16.0.4003.1' -ErrorAction 'Stop' |
            Should-BeTrue
        Test-SqlDscServerUpdatePackage -FilePath $fixturePath -KB 'KB5038325' -ErrorAction 'Stop' | Should-BeFalse
    }
}
