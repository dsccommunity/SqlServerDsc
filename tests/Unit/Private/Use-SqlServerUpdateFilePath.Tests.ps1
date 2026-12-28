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

    Context 'When credentials are supplied for a Windows network share' -Skip:($PSVersionTable.PSEdition -ne 'Desktop' -and -not $IsWindows) {
        BeforeAll {
            Mock -CommandName 'New-PSDrive'
            Mock -CommandName 'Remove-PSDrive'
        }

        It 'Should release the share connection after a failed operation' {
            InModuleScope -ScriptBlock {
                $mockCredential = [System.Management.Automation.PSCredential]::new(
                    'FixtureUser', [System.Security.SecureString]::new()
                )
                $mockPath = '\\fixture.invalid\approved\package.exe'

                Set-StrictMode -Version 1.0
                $null = {
                    Use-SqlServerUpdateFilePath -Path $mockPath -SourceCredential $mockCredential -Force -Operation {
                        throw 'Fixture cannot be read.'
                    }
                } | Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Fixture cannot be read.'
            }

            Should-Invoke -CommandName 'New-PSDrive' -Exactly -Times 1 -Scope It -ParameterFilter {
                $Root -eq '\\fixture.invalid\approved' -and $Credential.UserName -eq 'FixtureUser'
            }
            Should-Invoke -CommandName 'Remove-PSDrive' -Exactly -Times 1 -Scope It
        }

        It 'Should avoid connecting to the share in a preview with Force' {
            InModuleScope -ScriptBlock {
                $mockCredential = [System.Management.Automation.PSCredential]::new(
                    'FixtureUser', [System.Security.SecureString]::new()
                )
                $mockPath = '\\fixture.invalid\approved\package.exe'

                Set-StrictMode -Version 1.0
                Use-SqlServerUpdateFilePath -Path $mockPath -SourceCredential $mockCredential -Force -WhatIf -Operation {
                    throw 'Unexpected operation.'
                } | Should-BeNull
            }

            Should-NotInvoke -CommandName 'New-PSDrive'
        }
    }
}
