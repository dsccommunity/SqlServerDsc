[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Save-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    It 'Should save and return the exact signed CU1 executable' {
        $destination = Join-Path -Path $env:SQLSERVICING_FIXTURE_PATH -ChildPath 'SQLServer2022-KB5022375-x64.exe'

        $savedFile = Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath $destination -Force -ErrorAction 'Stop'

        Should-HaveType -Actual $savedFile -Expected ([System.IO.FileInfo])
        $savedFile.FullName | Should-Be $destination
        Test-SqlDscServerUpdatePackage -FilePath $savedFile.FullName -KB 'KB5022375' -Version '16.0.4003.1' -ErrorAction 'Stop' |
            Should-BeTrue
    }
}
