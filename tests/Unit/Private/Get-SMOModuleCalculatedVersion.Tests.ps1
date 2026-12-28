[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SMOModuleCalculatedVersion' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SMOModuleCalculatedVersion').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-SMOModuleCalculatedVersion').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
            }
        }
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Get-SMOModuleCalculatedVersion'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('PSModuleInfo')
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

    Context 'When passing in SQLServer module' {
        It 'Should return the correct version' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                    Name = 'SqlServer'
                    Version = [Version]::new(21, 1, 18068)
                }

                $sqlServerModule | Get-SMOModuleCalculatedVersion | Should-Be '21.1.18068'
            }
        }

        Context 'When module is in pre-release' {
            It 'Should return the correct version' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                        Name = 'SqlServer'
                        Version = [Version]::new(22, 0, 49)
                        PrivateData = @{
                            PSData = @{
                                PreRelease = 'preview1'
                            }
                        }
                    }

                    $sqlServerModule | Get-SMOModuleCalculatedVersion | Should-Be '22.0.49-preview1'
                }
            }
        }
    }

    Context 'When passing in SQLPS module' {
        It 'Should return the correct version' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                    Name = 'SQLPS'
                    Path = 'C:\Program Files (x86)\Microsoft SQL Server\130\Tools\PowerShell\Modules\SQLPS\Sqlps.ps1'
                }

                $sqlServerModule | Get-SMOModuleCalculatedVersion | Should-Be '13.0'
            }
        }
    }

    Context 'When passing in any other module' {
        It 'Should return the correct version' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                    Name = 'OtherModule'
                    Version = [Version]::new(1, 0, 0)
                }

                $sqlServerModule | Get-SMOModuleCalculatedVersion | Should-Be '1.0.0'
            }
        }

        Context 'When module is in pre-release' {
            It 'Should return the correct version' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                        Name = 'OtherModule'
                        Version = [Version]::new(1, 0, 0)
                        PrivateData = @{
                            PSData = @{
                                PreRelease = 'preview1'
                            }
                        }
                    }

                    $sqlServerModule | Get-SMOModuleCalculatedVersion | Should-Be '1.0.0-preview1'
                }
            }
        }
    }
}
