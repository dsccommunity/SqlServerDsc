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

    Context 'When two resource names reference the same language directory' {
        It 'Should reject the repeated directory reference' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'shared-language-directory.exe'
            & $mockHelperPath -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            $mockBytes = [System.IO.File]::ReadAllBytes($mockFilePath)
            # Add a second name entry pointing to the existing language directory at offset 0x40.
            [System.BitConverter]::GetBytes([System.UInt16] 2).CopyTo($mockBytes, 0x22E)
            [System.BitConverter]::GetBytes([System.UInt32] 2).CopyTo($mockBytes, 0x238)
            [System.Array]::Copy($mockBytes, 0x234, $mockBytes, 0x23C, 4)
            [System.IO.File]::WriteAllBytes($mockFilePath, $mockBytes)

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResources = @(Read-SqlServerUpdateVersionResource -FilePath $MockFilePath)

                $mockResources.Count | Should-Be 0
            }
        }
    }

    Context 'When two language entries need more than four MiB in total' {
        It 'Should reject the resource section without returning partial results' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'resource-decode-limit.exe'
            & $mockHelperPath -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            # Keep the section within four MiB. Two language entries use the same bytes,
            # so their combined decoded size would exceed the limit.
            $mockDataLength = 2MB + 2
            $mockSectionLength = 0x100 + $mockDataLength
            $mockBytes = [System.Byte[]]::new(0x200 + $mockSectionLength)
            [System.IO.File]::ReadAllBytes($mockFilePath).CopyTo($mockBytes, 0)
            [System.BitConverter]::GetBytes([System.UInt32] $mockSectionLength).CopyTo($mockBytes, 0x10C)
            [System.BitConverter]::GetBytes([System.UInt32] $mockSectionLength).CopyTo($mockBytes, 0x188)
            [System.BitConverter]::GetBytes([System.UInt16] 2).CopyTo($mockBytes, 0x24E)
            [System.BitConverter]::GetBytes([System.UInt32] 0).CopyTo($mockBytes, 0x258)
            [System.Array]::Copy($mockBytes, 0x254, $mockBytes, 0x25C, 4)
            [System.BitConverter]::GetBytes([System.UInt32] $mockDataLength).CopyTo($mockBytes, 0x264)
            [System.IO.File]::WriteAllBytes($mockFilePath, $mockBytes)

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResources = @(Read-SqlServerUpdateVersionResource -FilePath $MockFilePath)

                $mockResources.Count | Should-Be 0
            }
        }
    }
}
