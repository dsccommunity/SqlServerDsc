<#
    .SYNOPSIS
        Unit test for DSC_SqlConfiguration DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlConfiguration'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlConfiguration command metadata' {
    Context 'When checking Get-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlConfiguration\Get-TargetResource' {
    BeforeAll {
        Mock -CommandName Connect-SQL -MockWith {
            return New-Object -TypeName PSObject -Property @{
                Configuration = @{
                    Properties = @(
                        @{
                            DisplayName = 'user connections'
                            ConfigValue = 500
                        }
                    )
                }
            }
        }
    }

    Context 'When the system is in the desired state' {
        It 'Should return the same values as passed' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockGetTargetResourceParameters = @{
                    ServerName     = 'CLU01'
                    InstanceName   = 'ClusteredInstance'
                    OptionName     = 'user connections'
                    OptionValue    = 500
                    RestartService = $false
                    RestartTimeout = 120
                }

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.OptionName | Should-Be $mockGetTargetResourceParameters.OptionName
                $result.OptionValue | Should-Be $mockGetTargetResourceParameters.OptionValue
                $result.RestartService | Should-Be $mockGetTargetResourceParameters.RestartService
                $result.RestartTimeout | Should-Be $mockGetTargetResourceParameters.RestartTimeout
            }
        }

        It 'Should call Connect-SQL mock when getting the current state' {
            Should-Invoke -CommandName Connect-SQL -Scope Context -Times 1
        }
    }

    Context 'When an invalid option name is supplied' {
        It 'Should throw the correct error message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockGetTargetResourceParameters = @{
                    ServerName     = 'CLU01'
                    InstanceName   = 'MSSQLSERVER'
                    OptionName     = 'Does Not Exist'
                    OptionValue    = 1
                    RestartService = $false
                    RestartTimeout = 120
                }

                $errorMessage = [System.ArgumentException]::new(($script:localizedData.ConfigurationOptionNotFound -f $mockGetTargetResourceParameters.OptionName), 'OptionName').Message

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage $errorMessage
            }
        }
    }
}

Describe 'SqlConfiguration\Test-TargetResource' {
    BeforeAll {
        Mock -CommandName Get-TargetResource -MockWith {
            return @{
                ServerName     = 'CLU01'
                InstanceName   = 'ClusteredInstance'
                OptionName     = 'user connections'
                OptionValue    = 500
                RestartService = $false
                RestartTimeout = 120
            }
        }
    }

    Context 'When the system is in the desired state' {
        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestTargetResourceParameters = @{
                    ServerName     = 'CLU01'
                    InstanceName   = 'ClusteredInstance'
                    OptionName     = 'user connections'
                    OptionValue    = 500
                    RestartService = $false
                    RestartTimeout = 120
                }

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeTrue
            }

            Should-Invoke -CommandName Get-TargetResource -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state' {
        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestTargetResourceParameters = @{
                    ServerName     = 'CLU01'
                    InstanceName   = 'ClusteredInstance'
                    OptionName     = 'user connections'
                    OptionValue    = 400
                    RestartService = $false
                    RestartTimeout = 120
                }

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeFalse
            }

            Should-Invoke -CommandName Get-TargetResource -Scope It -Times 1
        }
    }
}

Describe 'SqlConfiguration\Set-TargetResource' {
    Context 'When the system is not in the desired state' {
        Context 'When setting option ''<OptionName>'' which has property IsDynamic set to <IsDynamic>' -ForEach @(
            @{
                OptionName = 'user connections'
                IsDynamic = $false
            }
            @{
                OptionName = 'show advanced options'
                IsDynamic = $true
            }
        ) {
            BeforeAll {
                Mock -CommandName Restart-SqlService
                Mock -CommandName Write-Warning
                Mock -CommandName Connect-SQL -MockWith {
                    $mock = New-Object -TypeName PSObject -Property @{
                        Configuration = @{
                            Properties = @(
                                @{
                                    DisplayName = $OptionName
                                    ConfigValue = 0
                                    IsDynamic   = $IsDynamic
                                }
                            )
                        }
                    }

                    # Add the Alter method.
                    $mock.Configuration | Add-Member -MemberType ScriptMethod -Name Alter -Value {
                        InModuleScope -ScriptBlock {
                            $script:mockAlterMethodCallCount += 1
                        }
                    }

                    return $mock
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    # Reset method call count before each It-block.
                    $script:mockAlterMethodCallCount = 0
                }
            }

            It 'Should call the correct mocks and mocked methods for setting <OptionName>' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters = @{
                        ServerName     = 'CLU01'
                        InstanceName   = 'ClusteredInstance'
                        OptionName     = $OptionName
                        OptionValue    = 1
                        RestartService = $false
                        RestartTimeout = 120
                    }

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    $script:mockAlterMethodCallCount | Should-Be 1
                }

                Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0

                if ($IsDynamic)
                {
                    Should-Invoke -CommandName Write-Warning -Exactly -Scope It -Times 0
                }
                else
                {
                    Should-Invoke -CommandName Write-Warning -Exactly -Scope It -Times 1
                }
            }

            Context 'When passing RestartService set to $true' {
                It 'Should call the correct mocks and mocked methods for setting <OptionName>' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters = @{
                            ServerName     = 'CLU01'
                            InstanceName   = 'ClusteredInstance'
                            OptionName     = $OptionName
                            OptionValue    = 1
                            RestartService = $true
                            RestartTimeout = 120
                        }

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    if ($IsDynamic)
                    {
                        Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
                        Should-Invoke -CommandName Write-Warning -Exactly -Scope It -Times 0
                    }
                    else
                    {
                        Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Write-Warning -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When an invalid option is passed' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    $mock = New-Object -TypeName PSObject -Property @{
                        Configuration = @{
                            Properties = @(
                                @{
                                    DisplayName = 'user connections'
                                    ConfigValue = 0
                                    IsDynamic   = $false
                                }
                            )
                        }
                    }

                    # Add the Alter method.
                    $mock.Configuration | Add-Member -MemberType ScriptMethod -Name Alter -Value {}

                    return $mock
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters = @{
                        ServerName     = 'CLU01'
                        InstanceName   = 'ClusteredInstance'
                        OptionName     = 'InvalidOptionName'
                        OptionValue    = 1
                        RestartService = $true
                        RestartTimeout = 120
                    }

                    $errorMessage = [System.ArgumentException]::new(($script:localizedData.ConfigurationOptionNotFound -f 'InvalidOptionName'), 'OptionName').Message

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage $errorMessage
                }
            }
        }
    }
}
