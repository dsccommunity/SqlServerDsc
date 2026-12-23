[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-Feature' -Tag 'Private' {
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
                    Should-Throw -ExceptionMessage '*Lookup failed*'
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
