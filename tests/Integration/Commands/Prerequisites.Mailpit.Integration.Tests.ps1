[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Prerequisites - Mailpit' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    It 'Should prepare the verified Mailpit executable for the SMTP delivery tests' {
        $download = @{
            Url             = 'https://github.com/axllent/mailpit/releases/download/v1.35.1/mailpit-windows-amd64.zip'
            DestinationPath = $TestDrive
            FileName        = 'mailpit.zip'
            Force           = $true
            Quiet           = $true
            ErrorAction     = 'Stop'
        }

        $archive = Save-SqlDscSqlServerMediaFile @download
        $hash = Get-FileHash -LiteralPath $archive.FullName -Algorithm SHA256 -ErrorAction 'Stop'
        $expectedHash = '9d2c3cff5066130b4ec441a6d4e8bc53bc291ad9eaaab640ae120f912d708d27'

        $hash.Hash | Should-Be $expectedHash -Because 'we must verify Mailpit v1.35.1 before extraction' -ErrorAction 'Stop'

        # Only the executable directory must outlive this file's TestDrive.
        $directoryId = [System.Guid]::NewGuid()
        $directory = Join-Path -Path $env:TEMP -ChildPath "Mailpit-$directoryId"
        Expand-Archive -LiteralPath $archive.FullName -DestinationPath $directory -ErrorAction 'Stop'
        $executable = Join-Path -Path $directory -ChildPath 'mailpit.exe'
        Test-Path -LiteralPath $executable -PathType Leaf | Should-BeTrue

        $env:SqlDscMailpitDirectoryId = $directoryId
        $env:SqlDscMailpitDirectory = $directory

        $env:SqlDscMailpitDirectoryId | Should-Be $directoryId.ToString() -Because 'cleanup checks the directory ID'
        $env:SqlDscMailpitDirectory | Should-Be $directory -Because 'the delivery tests use this path to start Mailpit'
    }
}
