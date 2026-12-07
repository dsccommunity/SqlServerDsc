BeforeAll {
    $integrationPath = Join-Path $PSScriptRoot '../../Integration/Commands/Prerequisites.Integration.Tests.ps1'
    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($integrationPath, [ref] $tokens, [ref] $parseErrors)
    if ($parseErrors.Count -gt 0) { throw $parseErrors[0] }
    $helper = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Wait-SqlIntegrationMediaVolume' }, $true)
    if ($null -eq $helper) { throw 'ISO readiness helper not found.' }
    . ([scriptblock]::Create($helper.Extent.Text))
    function Get-Volume {
        [CmdletBinding()]
        param($DiskImage)
    }
}

Describe 'SQL integration media readiness' {
    BeforeEach {
        $script:pollCount = 0
        $script:pathCheckCount = 0
        $script:now = [datetime] '2026-12-06T12:00:00'
        $image = [PSCustomObject] @{ DevicePath = 'MountedTestIso' }
        Mock -CommandName Get-Date -MockWith { $script:now }
        Mock -CommandName Start-Sleep -MockWith { $script:now = $script:now.AddSeconds($Seconds) }
        Mock -CommandName Get-Volume -MockWith { [PSCustomObject] @{ DriveLetter = 'e' } }
        Mock -CommandName Test-Path -MockWith { $true } -ParameterFilter { $LiteralPath -eq 'E:\setup.exe' }
    }

    It 'Should return the mounted setup drive immediately when ready' {
        $result = Wait-SqlIntegrationMediaVolume -DiskImage $image
        $result.DriveLetter | Should-Be 'E'
        $result.DrivePath | Should-Be 'E:\'
        Should-Invoke -CommandName Get-Volume -Exactly -Times 1 -ParameterFilter { $DiskImage -eq $image }
        Should-Invoke -CommandName Test-Path -Exactly -Times 1 -ParameterFilter { $LiteralPath -eq 'E:\setup.exe' -and $PathType -eq 'Leaf' }
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should wait for a volume that appears after attachment' {
        Mock -CommandName Get-Volume -MockWith {
            $script:pollCount++
            if ($script:pollCount -ge 3) { [PSCustomObject] @{ DriveLetter = 'E' } }
        }
        (Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 6).DriveLetter | Should-Be 'E'
        Should-Invoke -CommandName Get-Volume -Exactly -Times 3
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 2
    }

    It 'Should wait for drive-letter assignment on the mounted volume' {
        Mock -CommandName Get-Volume -MockWith {
            $script:pollCount++
            [PSCustomObject] @{ DriveLetter = $(if ($script:pollCount -eq 1) { $null } else { 'E' }) }
        }
        (Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 4).DriveLetter | Should-Be 'E'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1
    }

    It 'Should wait until setup.exe is accessible rather than accepting only a letter' {
        Mock -CommandName Test-Path -MockWith {
            $script:pathCheckCount++
            $script:pathCheckCount -gt 1
        } -ParameterFilter { $LiteralPath -eq 'E:\setup.exe' }
        (Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 4).DrivePath | Should-Be 'E:\'
        Should-Invoke -CommandName Get-Volume -Exactly -Times 2
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1
    }

    It 'Should time out with the mounted image and last missing-volume observation' {
        Mock -CommandName Get-Volume -MockWith { $null }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 4 } |
            Should-Throw -ExceptionMessage '*4 seconds*MountedTestIso*Get-Volume returned no volume*'
        Should-Invoke -CommandName Get-Volume -Exactly -Times 3
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 2
    }

    It 'Should report a drive without setup.exe on timeout' {
        Mock -CommandName Test-Path -MockWith { $false } -ParameterFilter { $LiteralPath -eq 'E:\setup.exe' }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 2 } |
            Should-Throw -ExceptionMessage '*setup.exe is not available*'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1
    }

    It 'Should identify a volume without a drive letter on timeout' {
        Mock -CommandName Get-Volume -MockWith { [PSCustomObject] @{ DriveLetter = $null } }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 2 } |
            Should-Throw -ExceptionMessage '*volume was reported without a usable drive letter*'
        Should-Invoke -CommandName Test-Path -Exactly -Times 0 -ParameterFilter { $LiteralPath -eq 'E:\setup.exe' }
    }

    It 'Should shorten the last delay to the remaining polling budget' {
        Mock -CommandName Get-Volume -MockWith { $null }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image -TimeoutSeconds 3 -PollIntervalSeconds 2 } |
            Should-Throw -ExceptionMessage '*3 seconds*'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -ParameterFilter { $Seconds -eq 2 }
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -ParameterFilter { $Seconds -eq 1 }
    }

    It 'Should reject ambiguous mounted volumes without selecting an unrelated drive' {
        Mock -CommandName Get-Volume -MockWith { @([PSCustomObject] @{ DriveLetter = 'E' }; [PSCustomObject] @{ DriveLetter = 'F' }) }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image } | Should-Throw -ExceptionMessage '*multiple drive-letter volumes*'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should propagate storage errors rather than hiding them as readiness delays' {
        Mock -CommandName Get-Volume -MockWith { throw 'Storage access denied' }
        { Wait-SqlIntegrationMediaVolume -DiskImage $image } | Should-Throw -ExceptionMessage '*Storage access denied*'
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }
}
