[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-SqlServerUpdatePublisher' {
    Context 'When the package has a valid Microsoft signature' -Skip:([System.Environment]::OSVersion.Platform -ne 'Win32NT') {
        BeforeAll {
            Mock -CommandName Get-AuthenticodeSignature -MockWith {
                [PSCustomObject] @{
                    Status = 'Valid'
                    SignerCertificate = [PSCustomObject] @{
                        Subject = 'CN=Microsoft Corporation'
                        Issuer = 'CN=Microsoft Code Signing PCA 2011'
                    }
                }
            }

            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'package.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'sample payload'
        }

        It 'Should accept the file with the expected content' {
            $mockDigest = Get-FileHash -LiteralPath $mockFilePath -Algorithm 'SHA256'

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath; MockHash = $mockDigest.Hash } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlServerUpdatePublisher -FilePath $MockFilePath -KB 'KB5038325' -Sha256 $MockHash

                $mockResult | Should-BeTrue
            }
        }

        It 'Should reject a mismatch with the published checksum' {
            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlServerUpdatePublisher -FilePath $MockFilePath -KB 'KB5038325' -Sha256 ('A' * 64)

                $mockResult | Should-BeFalse
            }
        }
    }
}
