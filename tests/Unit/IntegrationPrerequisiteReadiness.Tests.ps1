<#
    .SYNOPSIS
        Tests integration prerequisite readiness without storage or service changes.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Pester runtime variables are consumed by mocks and test blocks.')]
param ()

BeforeAll {
    $script:readinessModuleName = 'IntegrationPrerequisiteReadiness'
    Import-Module (Join-Path $PSScriptRoot '../TestHelpers/IntegrationPrerequisiteReadiness.psm1') -Force

    $PSDefaultParameterValues['Mock:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:readinessModuleName

    Mock Get-IntegrationReadinessTime {
        & (Get-Module 'IntegrationPrerequisiteReadiness') { $script:mockTime }
    }
    Mock Start-Sleep {
        & (Get-Module 'IntegrationPrerequisiteReadiness') {
            param ($DelayMilliseconds)
            $script:mockTime += $DelayMilliseconds / 1000
        } $Milliseconds
    }
    Mock Get-Volume {
        [PSCustomObject] @{ DriveLetter = 'E' }
    }
    Mock Test-Path { $true }
}

AfterAll {
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    Remove-Module $script:readinessModuleName
}

Describe 'IntegrationPrerequisiteReadiness' {
    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTime = 0.0
            $script:mockVolumeReads = 0
            $script:mockPathReads = 0
            $script:mockImage = New-CimInstance -ClassName 'MSFT_DiskImage' -Namespace 'root/Microsoft/Windows/Storage' -ClientOnly -Property @{ DevicePath = 'test-image' }
        }
    }

    Context 'When mounted media is already usable' {
        It 'Should return the letter and root without sleeping' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage
                $result.DriveLetter | Should-Be 'E'
                $result.DrivePath | Should-Be 'E:\'
                Should-Invoke Get-Volume -Exactly -Times 1 -Scope It -ParameterFilter {
                    [object]::ReferenceEquals($DiskImage, $script:mockImage)
                }
                Should-Invoke Test-Path -Exactly -Times 1 -Scope It -ParameterFilter {
                    $LiteralPath -eq 'E:\setup.exe' -and $PathType -eq 'Leaf'
                }
                Should-NotInvoke Start-Sleep -Scope It
            }
        }
    }

    Context 'When storage enumeration is delayed' {
        BeforeAll {
            Mock Get-Volume {
                $mockReadCount = & (Get-Module 'IntegrationPrerequisiteReadiness') {
                    $script:mockVolumeReads++
                    $script:mockVolumeReads
                }
                if ($mockReadCount -ge 3)
                {
                    [PSCustomObject] @{ DriveLetter = 'E' }
                }
            }
        }

        It 'Should poll only the supplied disk image until the volume appears' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 5 -PollIntervalSeconds 1
                $result.DriveLetter | Should-Be 'E'
                Should-Invoke Get-Volume -Exactly -Times 3 -Scope It -ParameterFilter {
                    [object]::ReferenceEquals($DiskImage, $script:mockImage)
                }
                Should-Invoke Start-Sleep -Exactly -Times 2 -Scope It
            }
        }
    }

    Context 'When drive-letter assignment is delayed' {
        BeforeAll {
            Mock Get-Volume {
                $mockReadCount = & (Get-Module 'IntegrationPrerequisiteReadiness') {
                    $script:mockVolumeReads++
                    $script:mockVolumeReads
                }
                if ($mockReadCount -lt 2)
                {
                    [PSCustomObject] @{ DriveLetter = $null }
                }
                else
                {
                    [PSCustomObject] @{ DriveLetter = 'E' }
                }
            }
        }

        It 'Should wait before constructing a usable drive path' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 5 -PollIntervalSeconds 1
                $result.DrivePath | Should-Be 'E:\'
                Should-Invoke Start-Sleep -Exactly -Times 1 -Scope It
                Should-Invoke Test-Path -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When setup media becomes accessible later' {
        BeforeAll {
            Mock Test-Path {
                & (Get-Module 'IntegrationPrerequisiteReadiness') {
                    $script:mockPathReads++
                    $script:mockPathReads -ge 3
                }
            }
        }

        It 'Should wait for setup.exe rather than accepting a drive letter alone' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 5 -PollIntervalSeconds 1
                $result.DrivePath | Should-Be 'E:\'
                Should-Invoke Test-Path -Exactly -Times 3 -Scope It
                Should-Invoke Start-Sleep -Exactly -Times 2 -Scope It
            }
        }
    }

    Context 'When no volume becomes available' {
        BeforeAll {
            Mock Get-Volume
        }

        It 'Should time out with the image identity and missing-volume condition' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 3 -PollIntervalSeconds 2 } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*test-image*volume*'
                $script:mockTime | Should-Be 3
                Should-NotInvoke Test-Path -Scope It
            }
        }

        It 'Should shorten the final sleep to the remaining budget' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 3 -PollIntervalSeconds 2 } |
                    Should-Throw -ExceptionType ([System.TimeoutException])
                Should-Invoke Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Milliseconds -eq 2000 }
                Should-Invoke Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Milliseconds -eq 1000 }
                Should-Invoke Start-Sleep -Exactly -Times 2 -Scope It
            }
        }
    }

    Context 'When a volume never receives a drive letter' {
        BeforeAll {
            Mock Get-Volume { [PSCustomObject] @{ DriveLetter = $null } }
        }

        It 'Should report the missing drive letter at timeout' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 2 -PollIntervalSeconds 1 } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*test-image*letter*'
                Should-NotInvoke Test-Path -Scope It
            }
        }
    }

    Context 'When setup.exe remains unavailable' {
        BeforeAll {
            Mock Test-Path { $false }
        }

        It 'Should report missing setup media at timeout' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage -TimeoutSeconds 2 -PollIntervalSeconds 1 } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*test-image*setup.exe*'
            }
        }
    }

    Context 'When the mounted image has ambiguous drive volumes' {
        BeforeAll {
            Mock Get-Volume {
                [PSCustomObject] @{ DriveLetter = 'E' }
                [PSCustomObject] @{ DriveLetter = 'F' }
            }
        }

        It 'Should reject ambiguous media without sleeping or choosing a drive' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage } |
                    Should-Throw -ExceptionType ([System.InvalidOperationException]) -ExceptionMessage '*ambiguous*'
                Should-NotInvoke Start-Sleep -Scope It
                Should-NotInvoke Test-Path -Scope It
            }
        }
    }

    Context 'When volume enumeration fails' {
        BeforeAll {
            Mock Get-Volume { throw [System.IO.IOException]::new('storage failure') }
        }

        It 'Should propagate the storage error without retrying' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage } |
                    Should-Throw -ExceptionType ([System.IO.IOException]) -ExceptionMessage 'storage failure'
                Should-Invoke Get-Volume -Exactly -Times 1 -Scope It
                Should-NotInvoke Start-Sleep -Scope It
            }
        }
    }

    Context 'When setup media cannot be inspected due to permissions' {
        BeforeAll {
            Mock Test-Path { throw [System.UnauthorizedAccessException]::new('media access denied') }
        }

        It 'Should propagate access denial instead of treating it as absent media' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationMediaVolume -DiskImage $script:mockImage } |
                    Should-Throw -ExceptionType ([System.UnauthorizedAccessException]) -ExceptionMessage 'media access denied'
                Should-NotInvoke Start-Sleep -Scope It
            }
        }
    }
}
