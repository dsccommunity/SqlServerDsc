[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Read-SqlServerUpdateVersionResource' {
    Context 'When the executable contains one version resource' {
        It 'Should return the embedded version text' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'synthetic.exe'
            & $mockHelperPath -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResource = Read-SqlServerUpdateVersionResource -FilePath $MockFilePath

                $mockResource.Contains('16.0.4135.4') | Should-BeTrue
                $mockResource.Contains('5038325') | Should-BeTrue
            }
        }
    }

    Context 'When the file has no PE header' {
        It 'Should return no version resources' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'invalid.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'not a portable executable'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResources = @(Read-SqlServerUpdateVersionResource -FilePath $MockFilePath)

                $mockResources.Count | Should-Be 0
            }
        }
    }
}
