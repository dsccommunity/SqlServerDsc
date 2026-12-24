[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-Feature' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Assert-Feature').ParameterSets.Count | Should-Be 1
            }
        }
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Assert-Feature'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('Feature')
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }
    }

    Context 'When the supported feature check fails' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsSupportedFeature -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Assert-Feature -Feature 'SQLENGINE' -ProductVersion '15' } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When feature is supported' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsSupportedFeature -MockWith {
                return $true
            }
        }

        It 'Should not throw an exception for a single feature' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Assert-Feature -Feature 'RS' -ProductVersion '14' -ErrorAction 'Stop'
            }
        }

        It 'Should not throw an exception for multiple features' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Assert-Feature -Feature 'RS', 'SQLENGINE' -ProductVersion '14' -ErrorAction 'Stop'
            }
        }
    }

    Context 'When feature is not supported' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsSupportedFeature -MockWith {
                return $false
            }
        }

        Context 'When passing a single feature' {
            Context 'When passing as a named parameter' {
                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = {
                            Assert-Feature -Feature 'RS' -ProductVersion 14
                        } | Should-Throw -ExceptionMessage ($script:localizedData.Feature_Assert_NotSupportedFeature -f 'RS', 14)
                    }
                }
            }

            Context 'When passing over the pipeline' {
                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = {
                            'RS' | Assert-Feature -ProductVersion 14
                        } | Should-Throw -ExceptionMessage ($script:localizedData.Feature_Assert_NotSupportedFeature -f 'RS', 14)
                    }
                }
            }
        }

        Context 'When passing multiple features' {
            Context 'When passing as a named parameter' {
                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = {
                            Assert-Feature -Feature @('RS', 'SQLENGINE') -ProductVersion 14
                        } | Should-Throw -ExceptionMessage ($script:localizedData.Feature_Assert_NotSupportedFeature -f 'RS', 14)
                    }
                }
            }

            Context 'When passing over the pipeline' {
                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = {
                            'RS', 'SQLENGINE' | Assert-Feature -ProductVersion 14
                        } | Should-Throw -ExceptionMessage ($script:localizedData.Feature_Assert_NotSupportedFeature -f 'RS', 14)
                    }
                }
            }
        }
    }
}
