[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlServerUpdateFileIdentity' {
    Context 'When the file supplies complete package metadata' {
        It 'Should distinguish a CU security release by its version resource' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'renamed.exe'
            & $mockHelperPath -Path $mockFilePath -Version '16.0.4140.3' -KB '5042578' -BuildLabel 'qfe-cu14-gdr1'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockPackage = Get-SqlServerUpdateFileIdentity -FilePath $MockFilePath

                $mockPackage.KB | Should-Be 'KB5042578'
                $mockPackage.Version | Should-Be ([System.Version] '16.0.4140.3')
                $mockPackage.BaselineVersion | Should-Be ([System.Version] '16.0.1000.6')
                $mockPackage.Architecture | Should-Be 'amd64'
                $mockPackage.UpdateType | Should-Be 'CumulativeUpdateGdr'
                $mockPackage.ServicingBranch | Should-Be 'CumulativeUpdate'
            }
        }
    }
}
