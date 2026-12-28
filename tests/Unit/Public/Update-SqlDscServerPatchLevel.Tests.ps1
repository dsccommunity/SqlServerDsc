[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Update-SqlDscServerPatchLevel' {
    Context 'When a repository contains several applicable releases' {
        Context 'When Windows requires a reboot before installation' {
            BeforeAll {
                Mock -CommandName Install-SqlDscServerUpdatePackage -MockWith {
                    [PSCustomObject] @{
                        Status         = 'SkippedPendingReboot'
                        RebootRequired = $true
                        ExitCode       = $null
                    }
                }
            }

            It 'Should preserve the pending reboot outcome' {
                $mockResult = Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -Force -AcceptLicensingTerms

                $mockResult.Status | Should-Be 'SkippedPendingReboot'
                $mockResult.RebootRequired | Should-BeTrue
                $mockResult.ExitCode | Should-Be $null
            }
        }
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    InstanceName    = $InstanceName
                    Version         = [System.Version] '16.0.4135.4'
                    Status          = 'Running'
                    ServicingBranch = 'CumulativeUpdate'
                    IsClustered     = $false
                    ProductLevel    = 'RTM'
                }
            }

            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith {
                foreach ($mockEntry in $mockFiles)
                {
                    [PSCustomObject] @{
                        Version         = [System.Version] $mockEntry.Version
                        UpdateType      = $mockEntry.Type
                        FilePath        = $mockEntry.Name
                        Architecture    = 'amd64'
                        BaselineVersion = [System.Version] '16.0.1000.6'
                    }
                }
            }

            Mock -CommandName Install-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    TargetVersion = $ExpectedVersion
                    Status        = 'Installed'
                }
            }

            $mockFiles = @(
                @{ Version = '16.0.4140.3'; Type = 'CumulativeUpdateGdr'; Name = 'security.exe' }
                @{ Version = '16.0.4140.4'; Type = 'CumulativeUpdate'; Name = 'later.exe' }
                @{ Version = '16.0.4135.4'; Type = 'CumulativeUpdate'; Name = 'installed.exe' }
            )
        }

        It 'Should select the highest eligible build with <MockMode>' -ForEach @(
            @{ MockMode = 'no limits'; MockLimits = @{}; MockTarget = '16.0.4140.4' }
            @{ MockMode = 'minimum met'; MockLimits = @{ MinimumVersion = '16.0.4135.4' }; MockTarget = '16.0.4140.4' }
            @{ MockMode = 'a ceiling'; MockLimits = @{ MaximumVersion = '16.0.4140.3' }; MockTarget = '16.0.4140.3' }
            @{
                MockMode   = 'equal bounds'
                MockLimits = @{
                    MinimumVersion = '16.0.4140.3'
                    MaximumVersion = '16.0.4140.3'
                }
                MockTarget = '16.0.4140.3'
            }
        ) {
            $mockResult = Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive @MockLimits -AcceptLicensingTerms -Force

            $mockResult.TargetVersion | Should-Be ([System.Version] $MockTarget)
            Should-Invoke -CommandName Install-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It
        }

        It 'Should skip installation for a preview even with Force' {
            $null = Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -WhatIf -Force

            Should-NotInvoke -CommandName Install-SqlDscServerUpdatePackage
        }

        It 'Should prevent installation without consent' {
            $null = { Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -Force } |
                Should-Throw -AllowNonTerminatingError

            Should-NotInvoke -CommandName Install-SqlDscServerUpdatePackage
        }

        It 'Should never apply an intermediate build below the minimum' {
            $mockError = {
                Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -MinimumVersion '16.0.4200.1' -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockExpected = InModuleScope -ScriptBlock { $script:localizedData.Resolve_SqlServerUpdate_NoCandidate }
            $mockError.Exception.Message | Should-Be ($mockExpected -f '16.0.4135.4', '16.0.4200.1', '16.0.4140.4')
            Should-NotInvoke -CommandName Install-SqlDscServerUpdatePackage
        }

        It 'Should warn without downgrading an instance above the ceiling' {
            $mockResult = Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -MaximumVersion '16.0.4135.3' -WarningVariable mockWarning

            $mockResult.Status | Should-Be 'AlreadyInstalled'
            $mockWarning.Count | Should-Be 1
            Should-NotInvoke -CommandName Install-SqlDscServerUpdatePackage
        }

        Context 'When a package is pinned' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
                    [PSCustomObject] @{
                        Version         = [System.Version] '16.0.4140.3'
                        UpdateType      = 'CumulativeUpdateGdr'
                        FilePath        = $FilePath
                        Architecture    = 'amd64'
                        BaselineVersion = [System.Version] '16.0.1000.6'
                    }
                }
            }

            It 'Should apply only the pinned file' {
                $mockResult = Update-SqlDscServerPatchLevel -InstanceName 'SQL' -Path $TestDrive -Package 'pin.exe' -Force -AcceptLicensingTerms

                $mockResult.TargetVersion | Should-Be ([System.Version] '16.0.4140.3')
                Should-Invoke -CommandName Install-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It -ParameterFilter {
                    $FilePath -eq (Join-Path -Path $TestDrive -ChildPath 'pin.exe')
                }
            }
        }

        Context 'When Setup reports <MockStatus>' -ForEach @(
            @{ MockStatus = 'RebootInitiated'; MockCode = 1641 }
            @{ MockStatus = 'RebootRequired'; MockCode = 3010 }
        ) {
            BeforeAll {
                Mock -CommandName Install-SqlDscServerUpdatePackage -MockWith {
                    [PSCustomObject] @{
                        Status         = $MockStatus
                        RebootRequired = $true
                        ExitCode       = $MockCode
                    }
                }
            }

            It 'Should leave later instances alone' {
                $mockResult = 'SQL', 'SECOND' | Update-SqlDscServerPatchLevel -Path $TestDrive -AcceptLicensingTerms -Force

                $mockResult.ExitCode | Should-Be $MockCode
                Should-Invoke -CommandName Install-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It
            }
        }
    }
    It 'Should have one parameter set with the documented inputs' {
        $mockSets = (Get-Command -Name 'Update-SqlDscServerPatchLevel').ParameterSets

        $mockSets.Count | Should-Be 1
        $mockSets[0].Name | Should-Be '__AllParameterSets'
        $mockSets[0].ToString() | Should-Be '[-InstanceName] <string> [[-Path] <string>] [[-Package] <string>] [[-MinimumVersion] <version>] [[-MaximumVersion] <version>] [[-ServicingPolicy] <string>] [[-BuildReferencePath] <string>] [[-SourceCredential] <pscredential>] [-AcceptLicensingTerms] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
    }

    It 'Should accept instance names by value' {
        $mockPipeline = (Get-Command -Name 'Update-SqlDscServerPatchLevel').ParameterSets[0].Parameters |
            Where-Object -FilterScript { $_.ValueFromPipeline }

        Should-BeCollection -Actual @($mockPipeline.Name) -Expected @('InstanceName')
    }

    It 'Should support the three servicing policies' {
        $mockValues = (Get-Command -Name 'Update-SqlDscServerPatchLevel').Parameters['ServicingPolicy'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValues.ValidValues -Expected @('CurrentBranch', 'Gdr', 'CumulativeUpdate') -IgnoreOrder
    }

    It 'Should declare the expected output type' {
        $mockTypes = @((Get-Command -Name 'Update-SqlDscServerPatchLevel').OutputType.Name)

        Should-BeCollection -Actual $mockTypes -Expected @('System.Management.Automation.PSCustomObject')
    }

    It 'Should require high impact confirmation' {
        $mockBinding = (Get-Command -Name 'Update-SqlDscServerPatchLevel').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When no package source is necessary' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Version         = [System.Version] '16.0.4135.4'
                    Status          = 'Running'
                    ServicingBranch = 'CumulativeUpdate'
                    IsClustered     = $false
                }
            }
        }

        It 'Should return the observed build without requiring license acceptance' {
            $mockResult = 'SQL' | Update-SqlDscServerPatchLevel -MinimumVersion '16.0.4135.4'

            $mockResult.Status | Should-Be 'AlreadyInstalled'
            $mockResult.InstalledVersion | Should-Be ([System.Version] '16.0.4135.4')
            $mockResult.RebootRequired | Should-BeFalse
            $mockResult.ExitCode | Should-Be $null
        }
    }
}
