[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Install-SqlDscReportingService' -Tag 'Public' {
    BeforeDiscovery {
        $prerequisiteCases = @(
            @{
                Scenario       = 'Edition and ProductKey are both specified'
                Options        = @{
                    Edition    = 'Developer'
                    ProductKey = 'dummy'
                }
                ErrorId        = 'Parameters'
                MessagePattern = '*(DRC0010)*'
                ExceptionType  = [System.ArgumentException]
                MockElevation  = $false
            }
            @{
                Scenario       = 'EditionUpgrade is specified without Edition or ProductKey'
                Options        = @{ EditionUpgrade = $true }
                ErrorId        = 'ARCP0002'
                MessagePattern = '*(DRC0051)*'
                ExceptionType  = [System.Exception]
                MockElevation  = $false
            }
            @{
                Scenario       = 'the elevation check fails'
                Options        = @{}
                ErrorId        = 'UserNotElevated'
                MessagePattern = 'Elevation required'
                ExceptionType  = [System.Exception]
                MockElevation  = $true
            }
        )
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Install-SqlDscReportingService').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Install-SqlDscReportingService'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MediaPath] <string> [[-ProductKey] <string>] [[-Edition] <string>] [[-LogPath] <string>] [[-InstallFolder] <string>] [[-Timeout] <uint>] -AcceptLicensingTerms [-EditionUpgrade] [-SuppressRestart] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Install-SqlDscReportingService'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MediaPath] <string> [[-ProductKey] <string>] [[-Edition] <string>] [[-LogPath] <string>] [[-InstallFolder] <string>] [[-Timeout] <uint32>] -AcceptLicensingTerms [-EditionUpgrade] [-SuppressRestart] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Install-SqlDscReportingService').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Install-SqlDscReportingService'
            MockParameterName  = 'Edition'
            MockExpectedValues = @('Developer', 'Evaluation', 'ExpressAdvanced')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Install-SqlDscReportingService').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Int32') -IgnoreOrder
    }

    Context 'When validating or running setup' {
        BeforeAll {
            $mediaPath = Join-Path -Path $TestDrive -ChildPath 'ReportingServices.exe'
            $null = New-Item -Path $mediaPath -ItemType File

            $setupParameters = @{
                AcceptLicensingTerms = $true
                MediaPath           = $mediaPath
                Force               = $true
                PassThru            = $true
            }

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Format-Path -MockWith { return $Path }
            Mock -CommandName Start-SqlSetupProcess -MockWith { return 0 }
        }

        Context 'When <Scenario>' -ForEach $prerequisiteCases {
            BeforeAll {
                if ($MockElevation)
                {
                    Mock -CommandName Assert-ElevatedUser -MockWith {
                        $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                            [System.Exception]::new('Elevation required'),
                            'UserNotElevated',
                            [System.Management.Automation.ErrorCategory]::InvalidOperation,
                            'Command parameters'
                        )

                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }
                }
            }

            It 'Should let a guarded caller catch the error without an exit code' {
                $records = @(
                    try
                    {
                        Install-SqlDscReportingService @setupParameters @Options -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $_
                    }
                )

                $records.Count | Should-Be 1
                $records[0].Exception | Should-HaveType $ExceptionType
                $records[0].Exception.Message | Should-BeLikeString $MessagePattern
                ($records[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be $ErrorId
                Should-NotInvoke -CommandName Format-Path
                Should-NotInvoke -CommandName Start-SqlSetupProcess
            }
        }

        Context 'When setup fails to launch' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    $cause = [System.ComponentModel.Win32Exception]::new(2)
                    throw [System.InvalidOperationException]::new('Setup failed to start', $cause)
                }
            }

            It 'Should let a guarded caller catch the launch failure and its cause without an exit code' {
                $records = @(
                    try
                    {
                        Install-SqlDscReportingService @setupParameters -ErrorAction 'Stop'
                    }
                    catch [System.InvalidOperationException]
                    {
                        $_
                    }
                )

                $records.Count | Should-Be 1
                $records[0].Exception.Message | Should-Be 'Setup failed to start'
                $records[0].Exception.InnerException.NativeErrorCode | Should-Be 2
                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
            }
        }

        Context 'When setup succeeds' {
            It 'Should launch setup once and return exit code 0' {
                $records = @(Install-SqlDscReportingService @setupParameters)

                $records.Count | Should-Be 1
                $records[0] | Should-Be 0
                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
            }
        }

        Context 'When setup succeeds and requires a reboot' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith { return 3010 }
            }

            It 'Should launch setup once, warn about the reboot, and return exit code 3010' {
                $expectedWarning = InModuleScope -ScriptBlock {
                    '{0} {1}' -f ($script:localizedData.SetupAction_SetupExitMessage -f 3010),
                    $script:localizedData.SetupAction_SetupSuccessfulRebootRequired
                }

                $records = @(Install-SqlDscReportingService @setupParameters 3>&1)

                $records.Count | Should-Be 2
                $records[0] | Should-HaveType ([System.Management.Automation.WarningRecord])
                $records[0].Message | Should-Be $expectedWarning
                $records[1] | Should-Be 3010
                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When installing SQL Server Reporting Services' {
        BeforeAll {
            Mock -CommandName Invoke-ReportServerSetupAction -RemoveParameterValidation @(
                'MediaPath'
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

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the Invoke-ReportServerSetupAction with Install action' {
                    Install-SqlDscReportingService -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Install -eq $true -and
                        $AcceptLicensingTerms -eq $true -and
                        $MediaPath -eq '\ReportingServices.exe'
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the Invoke-ReportServerSetupAction with Install action' {
                    Install-SqlDscReportingService -Force @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                        $Install -eq $true -and
                        $Force -eq $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call Invoke-ReportServerSetupAction' {
                    Install-SqlDscReportingService -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When using optional parameters' {
            BeforeAll {
                $installParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath           = '\ReportingServices.exe'
                    ProductKey          = '12345-12345-12345-12345-12345'
                    EditionUpgrade      = $true
                    LogPath             = 'C:\Logs\Install.log'
                    InstallFolder       = 'C:\Program Files\SSRS'
                    SuppressRestart     = $true
                    Timeout             = 3600
                    Force               = $true
                    ErrorAction         = 'Stop'
                }
            }

            It 'Should pass all parameters to Invoke-ReportServerSetupAction' {
                Install-SqlDscReportingService @installParameters

                Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                    $Install -eq $true -and
                    $AcceptLicensingTerms -eq $true -and
                    $MediaPath -eq '\ReportingServices.exe' -and
                    $ProductKey -eq '12345-12345-12345-12345-12345' -and
                    $EditionUpgrade -eq $true -and
                    $LogPath -eq 'C:\Logs\Install.log' -and
                    $InstallFolder -eq 'C:\Program Files\SSRS' -and
                    $SuppressRestart -eq $true -and
                    $Timeout -eq 3600 -and
                    $Force -eq $true
                } -Scope It -Times 1
            }
        }

        Context 'When using Edition instead of ProductKey' {
            BeforeAll {
                $installParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath           = '\PowerBIReportServer.exe'
                    Edition             = 'Evaluation'
                    Force               = $true
                    ErrorAction         = 'Stop'
                }
            }

            It 'Should pass the Edition parameter to Invoke-ReportServerSetupAction' {
                Install-SqlDscReportingService @installParameters

                Should-Invoke -CommandName Invoke-ReportServerSetupAction -Exactly -ParameterFilter {
                    $Install -eq $true -and
                    $Edition -eq 'Evaluation'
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
                $result = Install-SqlDscReportingService -PassThru @mockDefaultParameters

                $result | Should-Be 3010
                $result | Should-HaveType ([System.Int32])

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }

            It 'Should not return an exit code when PassThru is not specified' {
                $result = Install-SqlDscReportingService @mockDefaultParameters

                $result | Should-BeFalsy

                Should-Invoke -CommandName Invoke-ReportServerSetupAction
            }
        }
    }
}
