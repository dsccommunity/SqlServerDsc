[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Use-SqlServerUpdateFilePath' {
    Context 'When accessing a local FileSystem path' {
        It 'Should pass the native path to an operation and return its output' {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'approved [1].exe'
            Set-Content -LiteralPath $mockPath -Value 'package contents'
            $mockProviderPath = "FileSystem::$mockPath"

            InModuleScope -Parameters @{ MockProviderPath = $mockProviderPath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Use-SqlServerUpdateFilePath -Path $MockProviderPath -Operation {
                    param ($mockNativePath)

                    [System.IO.File]::ReadAllText($mockNativePath)
                }

                $mockResult.Trim() | Should-Be 'package contents'
            }
        }

        It 'Should report an error from the operation' {
            InModuleScope -Parameters @{ MockPath = $TestDrive } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = {
                    Use-SqlServerUpdateFilePath -Path $MockPath -Operation { throw 'Fixture cannot be read.' }
                } | Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Fixture cannot be read.'
            }
        }
    }

    Context 'When the path belongs to another provider' {
        It 'Should reject the path before executing the operation' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = {
                    Use-SqlServerUpdateFilePath -Path 'Env:PATH' -Operation { throw 'Unexpected operation.' }
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'USSUFP0001,Use-SqlServerUpdateFilePath'
            }
        }
    }
}
