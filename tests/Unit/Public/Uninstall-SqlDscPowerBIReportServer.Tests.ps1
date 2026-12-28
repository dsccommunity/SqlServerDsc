[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Uninstall-SqlDscPowerBIReportServer' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Uninstall-SqlDscPowerBIReportServer').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Uninstall-SqlDscPowerBIReportServer'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MediaPath] <string> [[-LogPath] <string>] [[-Timeout] <uint>] [-SuppressRestart] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'Uninstall-SqlDscPowerBIReportServer'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MediaPath] <string> [[-LogPath] <string>] [[-Timeout] <uint32>] [-SuppressRestart] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Uninstall-SqlDscPowerBIReportServer').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Uninstall-SqlDscPowerBIReportServer').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Int32') -IgnoreOrder
    }

    Context 'When uninstalling SQL Server BI Report Server' {
        BeforeAll {
            Mock -CommandName Invoke-ReportServerSetupAction -RemoveParameterValidation @(
                'MediaPath'
            )
        }

        Context 'When using mandatory parameters only' {
            BeforeAll {
                $mockDefaultParameters = @{
                    MediaPath   = '\PowerBIReportServer.exe'
                    ErrorAction = 'Stop'
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Invoke-ReportServerSetupAction -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation @('MediaPath', 'InstallFolder')
                }

                It 'Should propagate the launch failure' {
                    $null = { Uninstall-SqlDscPowerBIReportServer -Force @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the Invoke-ReportServerSetupAction with Uninstall action' {
                    Uninstall-SqlDscPowerBIReportServer -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Uninstall -eq $true -and
                        $MediaPath -eq '\PowerBIReportServer.exe'
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the Invoke-ReportServerSetupAction with Uninstall action' {
                    Uninstall-SqlDscPowerBIReportServer -Force @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Uninstall -eq $true -and
                        $Force -eq $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call Invoke-ReportServerSetupAction' {
                    Uninstall-SqlDscPowerBIReportServer -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When using optional parameters' {
            BeforeAll {
                $uninstallParameters = @{
                    MediaPath       = '\PowerBIReportServer.exe'
                    LogPath         = 'C:\Logs\Uninstall.log'
                    SuppressRestart = $true
                    Timeout         = 3600
                    Force           = $true
                    ErrorAction     = 'Stop'
                }
            }

            It 'Should pass all parameters to Invoke-ReportServerSetupAction' {
                Uninstall-SqlDscPowerBIReportServer @uninstallParameters

                Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                    $Uninstall -eq $true -and
                    $MediaPath -eq '\PowerBIReportServer.exe' -and
                    $LogPath -eq 'C:\Logs\Uninstall.log' -and
                    $SuppressRestart -eq $true -and
                    $Timeout -eq 3600 -and
                    $Force -eq $true
                } -Scope It -Times 1
            }
        }

        Context 'When using PassThru parameter' {
            BeforeAll {
                $mockDefaultParameters = @{
                    MediaPath           = '\PowerBIReportServer.exe'
                    Force               = $true
                    ErrorAction         = 'Stop'
                }

                # Mock the Invoke-ReportServerSetupAction to return an exit code
                Mock -CommandName Invoke-ReportServerSetupAction -MockWith {
                    return 3010
                }
            }

            It 'Should return the exit code when PassThru is specified' {
                $result = Uninstall-SqlDscPowerBIReportServer -PassThru @mockDefaultParameters

                $result | Should-Be 3010
                $result | Should-HaveType ([System.Int32])

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }

            It 'Should not return an exit code when PassThru is not specified' {
                $result = Uninstall-SqlDscPowerBIReportServer @mockDefaultParameters

                $result | Should-BeFalsy

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }
        }
    }
}
