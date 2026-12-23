[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Repair-SqlDscReportingService' -Tag 'Public' {
    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MediaPath] <string> [[-ProductKey] <string>] [[-Edition] <string>] [[-LogPath] <string>] [[-InstallFolder] <string>] [[-Timeout] <uint>] -AcceptLicensingTerms [-EditionUpgrade] [-SuppressRestart] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Repair-SqlDscReportingService').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name       = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name       = 'ParameterListAsString'
                    Expression = { Format-TestParameterSet -ParameterSet $_ }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    Context 'When repairing SQL Server Reporting Services' {
        BeforeAll {
            Mock -CommandName Invoke-ReportServerSetupAction -RemoveParameterValidation @(
                'MediaPath',
                'InstallFolder'
            )
        }

        Context 'When using mandatory parameters only' {
            BeforeAll {
                $mockDefaultParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath           = '\ReportingServices.exe'
                    ErrorAction         = 'Stop'
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Invoke-ReportServerSetupAction -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation @('MediaPath', 'InstallFolder')
                }

                It 'Should propagate the launch failure' {
                    $null = { Repair-SqlDscReportingService -Force @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the Invoke-ReportServerSetupAction with Repair action' {
                    Repair-SqlDscReportingService -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Repair -eq $true -and
                        $AcceptLicensingTerms -eq $true -and
                        $MediaPath -eq '\ReportingServices.exe'
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the Invoke-ReportServerSetupAction with Repair action' {
                    Repair-SqlDscReportingService -Force @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Repair -eq $true -and
                        $Force -eq $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call Invoke-ReportServerSetupAction' {
                    Repair-SqlDscReportingService -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When using optional parameters' {
            BeforeAll {
                $repairParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath           = '\ReportingServices.exe'
                    ProductKey          = '12345-12345-12345-12345-12345'
                    EditionUpgrade      = $true
                    LogPath             = 'C:\Logs\Repair.log'
                    InstallFolder       = 'C:\Program Files\SSRS'
                    SuppressRestart     = $true
                    Timeout             = 3600
                    Force               = $true
                    ErrorAction         = 'Stop'
                }
            }

            It 'Should pass all parameters to Invoke-ReportServerSetupAction' {
                Repair-SqlDscReportingService @repairParameters

                Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                    $Repair -eq $true -and
                    $AcceptLicensingTerms -eq $true -and
                    $MediaPath -eq '\ReportingServices.exe' -and
                    $ProductKey -eq '12345-12345-12345-12345-12345' -and
                    $EditionUpgrade -eq $true -and
                    $LogPath -eq 'C:\Logs\Repair.log' -and
                    $InstallFolder -eq 'C:\Program Files\SSRS' -and
                    $SuppressRestart -eq $true -and
                    $Timeout -eq 3600 -and
                    $Force -eq $true
                } -Scope It -Times 1
            }
        }

        Context 'When using Edition instead of ProductKey' {
            BeforeAll {
                $repairParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath           = '\PowerBIReportServer.exe'
                    Edition             = 'Developer'
                    Force               = $true
                    ErrorAction         = 'Stop'
                }
            }

            It 'Should pass the Edition parameter to Invoke-ReportServerSetupAction' {
                Repair-SqlDscReportingService @repairParameters

                Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                    $Repair -eq $true -and
                    $Edition -eq 'Developer'
                } -Scope It -Times 1
            }
        }

        Context 'When using PassThru parameter' {
            BeforeAll {
                $mockDefaultParameters = @{
                    AcceptLicensingTerms = $true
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
                $result = Repair-SqlDscReportingService -PassThru @mockDefaultParameters

                $result | Should-Be 3010
                $result | Should-HaveType ([System.Int32])

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }

            It 'Should not return an exit code when PassThru is not specified' {
                $result = Repair-SqlDscReportingService @mockDefaultParameters

                $result | Should-BeFalsy

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }
        }
    }
}
