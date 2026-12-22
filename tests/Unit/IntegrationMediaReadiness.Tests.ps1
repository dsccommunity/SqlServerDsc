BeforeDiscovery {
    Import-Module (Join-Path $PSScriptRoot '../TestHelpers/IntegrationMediaReadiness.psm1') -Force -ErrorAction Stop
}

Describe 'Mounted integration media readiness' {
    InModuleScope IntegrationMediaReadiness {
        BeforeAll {
            # Storage commands are unavailable on non-Windows test hosts.
            if (-not (Get-Command Get-Volume -ErrorAction SilentlyContinue))
            {
                function script:Get-Volume { param ($DiskImage) }
            }
        }

        BeforeEach {
            $script:elapsed = 0.0
            $script:observations = 0
            $image = [Microsoft.Management.Infrastructure.CimInstance]::new('MSFT_DiskImage')
            $image.CimInstanceProperties.Add(
                [Microsoft.Management.Infrastructure.CimProperty]::Create('DevicePath', '\\.\CDROM1', [Microsoft.Management.Infrastructure.CimType]::String, [Microsoft.Management.Infrastructure.CimFlags]::None)
            )
            Mock Get-SqlIntegrationMediaTime { $script:elapsed }
            Mock Start-Sleep { param ($Milliseconds) $script:elapsed += $Milliseconds / 1000.0 }
            Mock Get-Volume { [PSCustomObject] @{ DriveLetter = 'R' } }
            Mock Test-Path { $true }
        }

        It 'Returns the mounted image drive immediately when setup.exe is accessible' {
            $result = Wait-SqlIntegrationMediaVolume -DiskImage $image
            $result.DriveLetter | Should-Be 'R'
            $result.DrivePath | Should-Be 'R:\'
            Should-Invoke Get-Volume -Times 1 -Exactly -ParameterFilter { $DiskImage -eq $image -and $ErrorAction -eq 'Stop' }
            Should-Invoke Test-Path -Times 1 -Exactly -ParameterFilter { $LiteralPath -eq 'R:\setup.exe' -and $PathType -eq 'Leaf' }
            Should-Invoke Start-Sleep -Times 0 -Exactly
        }

        It 'Waits for a volume and then a usable drive letter' {
            Mock Get-Volume {
                $script:observations++
                if ($script:observations -eq 2) { [PSCustomObject] @{ DriveLetter = $null } }
                if ($script:observations -ge 3) { [PSCustomObject] @{ DriveLetter = 'R' } }
            }
            (Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 6 -PollIntervalSeconds 1).DriveLetter | Should-Be 'R'
            Should-Invoke Get-Volume -Times 3 -Exactly
            Should-Invoke Start-Sleep -Times 2 -Exactly
        }

        It 'Waits until setup.exe is accessible' {
            Mock Test-Path { $script:observations++; $script:observations -gt 1 }
            (Wait-SqlIntegrationMediaVolume -DiskImage $image -PollIntervalSeconds 1).DriveLetter | Should-Be 'R'
            Should-Invoke Start-Sleep -Times 1 -Exactly
        }

        It 'Retries a drive-not-yet-visible error from setup.exe inspection' {
            Mock Test-Path {
                $script:observations++
                if ($script:observations -eq 1) { throw [System.Management.Automation.DriveNotFoundException]::new('Not visible yet') }
                $true
            }
            (Wait-SqlIntegrationMediaVolume -DiskImage $image -PollIntervalSeconds 1).DriveLetter | Should-Be 'R'
        }

        It 'Times out with the last missing-volume observation and caps the final delay' {
            Mock Get-Volume { @() }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 2.5 -PollIntervalSeconds 2 } |
                Should-Throw '*No volume*'
            $script:elapsed | Should-Be 2.5
            Should-Invoke Start-Sleep -Times 1 -Exactly -ParameterFilter { $Milliseconds -eq 500 }
        }

        It 'Reports a missing drive letter at timeout' {
            Mock Get-Volume { [PSCustomObject] @{ DriveLetter = $null } }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 1 } | Should-Throw '*drive letter*'
        }

        It 'Reports inaccessible setup.exe at timeout' {
            Mock Test-Path { $false }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 1 } | Should-Throw '*setup.exe*'
        }

        It 'Rejects ambiguous drive volumes without polling' {
            Mock Get-Volume { @([PSCustomObject] @{ DriveLetter = 'R' }, [PSCustomObject] @{ DriveLetter = 'S' }) }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image } | Should-Throw '*ambiguous*'
            Should-Invoke Start-Sleep -Times 0 -Exactly
        }

        It 'Propagates unexpected storage failures immediately' {
            Mock Get-Volume { throw 'storage-inspection-denied' }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image } | Should-Throw '*storage-inspection-denied*'
            Should-Invoke Start-Sleep -Times 0 -Exactly
        }

        It 'Propagates access errors instead of waiting for setup.exe' {
            Mock Test-Path { throw [System.UnauthorizedAccessException]::new('setup-access-denied') }
            $null = { Wait-SqlIntegrationMediaVolume -DiskImage $image } | Should-Throw '*setup-access-denied*'
            Should-Invoke Start-Sleep -Times 0 -Exactly
        }
    }
}
