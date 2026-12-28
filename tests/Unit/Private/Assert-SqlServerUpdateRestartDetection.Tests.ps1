[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Assert-SqlServerUpdateRestartDetection' {
    Context 'When the loaded restart command comes from <MockRelease> <MockPrerelease>' -ForEach @(
        @{ MockRelease = '0.24.6'; MockPrerelease = 'preview0001'; MockBlocked = $true }
        @{ MockRelease = '0.24.6'; MockPrerelease = ''; MockBlocked = $true }
        @{ MockRelease = '0.24.7'; MockPrerelease = 'preview0001'; MockBlocked = $false }
        @{ MockRelease = '1.0.0'; MockPrerelease = ''; MockBlocked = $false }
    ) {
        BeforeAll {
            Mock -CommandName Get-Command -ParameterFilter { $Name -like '*Test-PendingRestart' } -MockWith {
                [PSCustomObject] @{
                    Module = @{
                        Name        = 'DscResource.Common'
                        Version     = [System.Version] $MockRelease
                        PrivateData = @{
                            PSData = @{ Prerelease = $MockPrerelease }
                        }
                    }
                }
            }
        }

        It 'Should block only affected versions before Setup' {
            InModuleScope -Parameters @{ mockBlocked = $MockBlocked } -ScriptBlock {
                Set-StrictMode -Version 1.0
                if ($mockBlocked)
                {
                    $mockError = { Assert-SqlServerUpdateRestartDetection } | Should-Throw -AllowNonTerminatingError

                    $mockError.FullyQualifiedErrorId | Should-MatchString '^ASSURD0001,'
                }
                else
                {
                    Assert-SqlServerUpdateRestartDetection | Should-BeNull
                }
            }
        }
    }
}
