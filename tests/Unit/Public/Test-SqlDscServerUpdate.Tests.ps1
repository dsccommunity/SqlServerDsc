[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-SqlDscServerUpdate' {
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
    }

    It 'Should have one parameter set with the documented inputs' {
        $mockSets = (Get-Command -Name 'Test-SqlDscServerUpdate').ParameterSets

        $mockSets.Count | Should-Be 1
        $mockSets[0].Name | Should-Be '__AllParameterSets'
        $mockSets[0].ToString() | Should-Be '[-InstanceName] <string> [[-Path] <string>] [[-Package] <string>] [[-MinimumVersion] <version>] [[-MaximumVersion] <version>] [[-ServicingPolicy] <string>] [[-BuildReferencePath] <string>] [[-SourceCredential] <pscredential>] [-Detailed] [<CommonParameters>]'
    }

    It 'Should accept instance names by value' {
        $mockPipeline = (Get-Command -Name 'Test-SqlDscServerUpdate').ParameterSets[0].Parameters |
            Where-Object -FilterScript { $_.ValueFromPipeline }

        Should-BeCollection -Actual @($mockPipeline.Name) -Expected @('InstanceName')
    }

    It 'Should support the three servicing policies' {
        $mockValues = (Get-Command -Name 'Test-SqlDscServerUpdate').Parameters['ServicingPolicy'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValues.ValidValues -Expected @('CurrentBranch', 'Gdr', 'CumulativeUpdate') -IgnoreOrder
    }

    It 'Should declare the expected output type' {
        $mockTypes = @((Get-Command -Name 'Test-SqlDscServerUpdate').OutputType.Name)

        Should-BeCollection -Actual $mockTypes -Expected @('System.Boolean', 'System.Management.Automation.PSCustomObject')
    }

    Context 'When requesting the details of a baseline check' {
        It 'Should return the observed build without a reason for a satisfied minimum' {
            $mockResult = Test-SqlDscServerUpdate -InstanceName 'SQL' -MinimumVersion '16.0.4003.1' -Detailed

            $mockResult.Build.Version | Should-Be ([System.Version] '16.0.4135.4')
            $mockResult.ReasonCode | Should-BeNull
            $mockResult.Reason | Should-BeNull
            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It
        }

        It 'Should explain the unmet minimum without offering a package' {
            $mockResult = Test-SqlDscServerUpdate -InstanceName 'SQL' -MinimumVersion '16.0.4140.3' -Detailed

            $mockResult.ReasonCode | Should-Be 'MinimumVersion'
            $mockResult.Reason | Should-MatchString '16\.0\.4140\.3'
            $mockResult.TargetVersion | Should-BeNull
        }
    }

    Context 'When the repository changes between checks' {
        It 'Should report a missing pin as drift and leave failed directory reads distinct' {
            Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -Package 'missing.exe' -ErrorAction 'Stop' |
                Should-BeFalse
        }
        It 'Should accept an empty directory only if the minimum is met' {
            $mockFiles = @()

            Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive | Should-BeTrue
            Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -MinimumVersion '16.0.4140.3' | Should-BeFalse
        }

        Context 'When the instance is on RTM' {
            BeforeAll {
                Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                    [PSCustomObject] @{
                        Version         = [System.Version] '16.0.1000.6'
                        Status          = 'Running'
                        ServicingBranch = 'Rtm'
                        IsClustered     = $false
                    }
                }
            }

            It 'Should explain that a cumulative update is required to change branches' {
                $mockFiles = @()
                $mockResult = Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -ServicingPolicy 'CumulativeUpdate' -Detailed

                $mockResult.ReasonCode | Should-Be 'ServicingPolicy'
                $mockResult.Reason | Should-MatchString 'cumulative update'
            }

            It 'Should require explicit consent to change branches' {
                $mockFiles = @{ Version = '16.0.4135.4'; Type = 'CumulativeUpdate'; Name = 'cu.exe' }

                Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive | Should-BeTrue
                Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -ServicingPolicy 'CumulativeUpdate' | Should-BeFalse

                $mockFiles = @{ Version = '16.0.1125.1'; Type = 'Gdr'; Name = 'gdr.exe' }

                Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive | Should-BeFalse
            }
        }
        It 'Should fail if the servicing branch of a same-version family package is unknown' {
            $mockFiles = @{ Version = '16.0.4140.3'; Type = 'Unknown'; Name = 'unknown.exe' }

            $null = { Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -ErrorAction 'Stop' } |
                Should-Throw
        }
        BeforeAll {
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
        }

        It 'Should identify the newer approved build' {
            $mockFiles = @{ Version = '16.0.4140.3'; Type = 'CumulativeUpdateGdr'; Name = 'security.exe' }
            $mockResult = Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -Detailed

            $mockResult.ReasonCode | Should-Be 'InstalledVersion'
            $mockResult.TargetVersion | Should-Be ([System.Version] '16.0.4140.3')
            $mockResult.Reason | Should-MatchString '16\.0\.4140\.3'
            $mockResult.Reason | Should-MatchString '16\.0\.4135\.4'
        }

        It 'Should ignore GDR and other major versions then detect a new CU security update' {
            $mockFiles = @(
                @{ Version = '16.0.1125.1'; Type = 'Gdr'; Name = 'gdr.exe' }
                @{ Version = '17.0.4200.7'; Type = 'CumulativeUpdate'; Name = 'wrong.exe' }
            )

            Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive | Should-BeTrue

            $mockFiles += @{ Version = '16.0.4140.3'; Type = 'CumulativeUpdateGdr'; Name = 'security.exe' }

            Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive | Should-BeFalse
        }
    }

    Context 'When the path is unreadable' {
        BeforeAll {
            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith { throw 'Access denied' }
        }

        It 'Should report a read failure separately from drift' {
            $mockResult = @(Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0].Exception.Message | Should-Be 'Access denied'
            $mockResult[1] | Should-BeFalse
        }

        It 'Should return only the error if a detailed assessment fails' {
            $mockResult = @(Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -Detailed -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0].Exception.Message | Should-Be 'Access denied'
        }
    }

    Context 'When an instance or policy is unsuitable' {
        It 'Should reject a GDR policy on an installed CU' {
            $null = { Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive -ServicingPolicy 'Gdr' -ErrorAction 'Stop' } |
                Should-Throw
        }

        It 'Should reject a pin with a limit or a path outside the folder' -ForEach @(
            @{ MockArguments = @{ Package = 'one.exe'; MinimumVersion = '16.0.4135.4' } }
            @{ MockArguments = @{ Package = 'one.exe'; MaximumVersion = '16.0.4135.4' } }
            @{ MockArguments = @{ Package = '..\one.exe' } }
            @{ MockArguments = @{ MinimumVersion = '16.0.4140.3'; MaximumVersion = '16.0.4135.4' } }
        ) {
            $null = { Test-SqlDscServerUpdate -InstanceName 'SQL' -Path $TestDrive @MockArguments -ErrorAction 'Stop' } |
                Should-Throw
        }
    }

    Context 'When a minimum is specified without a repository' {
        It 'Should include the fourth component in a baseline check' {
            Test-SqlDscServerUpdate -InstanceName 'SQL' -MinimumVersion '16.0.4135.4' | Should-BeTrue
            Test-SqlDscServerUpdate -InstanceName 'SQL' -MinimumVersion '16.0.4135.5' | Should-BeFalse
        }
    }
}
