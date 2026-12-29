[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Use-SqlServerUpdatePackageLock' {
    Context 'When a second operation requests the same destination' {
        It 'Should block only that destination and release the lock after the error' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'approved.exe'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = {
                    Use-SqlServerUpdatePackageLock -FilePath $MockFilePath -Force -Operation {
                        Use-SqlServerUpdatePackageLock -FilePath "$MockFilePath.other" -Force -ErrorAction 'Stop' -Operation {
                            Set-Content -LiteralPath "$MockFilePath.other" -Value 'other package'
                        }

                        Set-StrictMode -Version 1.0
                        Use-SqlServerUpdatePackageLock -FilePath $MockFilePath -Force -ErrorAction 'Stop' -Operation {
                            Set-Content -LiteralPath $MockFilePath -Value 'unexpected replacement'
                        }
                    }
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'USSUPL0001,Use-SqlServerUpdatePackageLock'
            }

            Get-Content -LiteralPath "$mockFilePath.other" | Should-Be 'other package'
            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
            Test-Path -LiteralPath "$mockFilePath.lock" | Should-BeFalse
        }
    }

    Context 'When previewing a package change' {
        It 'Should skip the operation even with Force' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'preview.exe'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Use-SqlServerUpdatePackageLock -FilePath $MockFilePath -Force -WhatIf -Operation {
                    Set-Content -LiteralPath $MockFilePath -Value 'unexpected change' -WhatIf:$false
                }
            }

            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
        }
    }
}
