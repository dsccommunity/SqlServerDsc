[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

BeforeAll {
    # Pester 6 no longer falls through to the real command when no -ParameterFilter
    # matches; add a forwarding default so unmatched Test-Path calls run the real
    # cmdlet as they did under Pester 5.
    Mock -CommandName Test-Path -MockWith {
        & (Get-Command -Name 'Test-Path' -CommandType Cmdlet) @PesterBoundParameters
    }

    # Adding these mocks to handle the ValidateScript blocks
    Mock -CommandName Test-Path -ParameterFilter {
        $Path -match 'setup\.exe'
    } -MockWith {
        return $true
    }

    Mock -CommandName Test-Path -ParameterFilter {
        $PathType -eq 'Container'
    } -MockWith {
        return $true
    }
}

Describe 'Invoke-ReportServerSetupAction' -Tag 'Private' {
    BeforeDiscovery {
        $pathCases = @(
            @{
                PathName    = 'MediaPath'
                InvalidPath = 'C:\Media\setup.exe'
            }
            @{
                PathName    = 'LogPath'
                InvalidPath = 'C:\Logs\setup.log'
            }
            @{
                PathName    = 'InstallFolder'
                InvalidPath = 'C:\Programs\SSRS'
            }
        )
    }

    Context 'When formatting <PathName> fails' -ForEach $pathCases {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            Mock -CommandName Start-SqlSetupProcess -RemoveParameterValidation 'FilePath'

            Mock -CommandName Format-Path -MockWith {
                if ($Path -eq $InvalidPath)
                {
                    throw 'Path conversion failed'
                }

                return $Path
            }
        }

        It 'Should stop before launching setup' {
            InModuleScope -ScriptBlock {
                $mockParameters = @{
                    Install              = $true
                    AcceptLicensingTerms = $true
                    MediaPath            = 'C:\Media\setup.exe'
                    LogPath              = 'C:\Logs\setup.log'
                    InstallFolder        = 'C:\Programs\SSRS'
                    Confirm              = $false
                }

                Set-StrictMode -Version 1.0
                $null = { Invoke-ReportServerSetupAction @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Path conversion failed'
            }

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }
    }

    It 'Should have exactly three parameter sets' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            (Get-Command -Name 'Invoke-ReportServerSetupAction').ParameterSets.Count | Should-Be 3
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> [-ProductKey <string>] [-EditionUpgrade] [-Edition <string>] [-LogPath <string>] [-InstallFolder <string>] [-SuppressRestart] [-Timeout <uint>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Uninstall'
            # cSpell: disable-next
            MockExpectedParameters = '-Uninstall -MediaPath <string> [-LogPath <string>] [-SuppressRestart] [-Timeout <uint>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Repair'
            # cSpell: disable-next
            MockExpectedParameters = '-Repair -AcceptLicensingTerms -MediaPath <string> [-ProductKey <string>] [-EditionUpgrade] [-Edition <string>] [-LogPath <string>] [-InstallFolder <string>] [-SuppressRestart] [-Timeout <uint>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> [-ProductKey <string>] [-EditionUpgrade] [-Edition <string>] [-LogPath <string>] [-InstallFolder <string>] [-SuppressRestart] [-Timeout <uint32>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Uninstall'
            # cSpell: disable-next
            MockExpectedParameters = '-Uninstall -MediaPath <string> [-LogPath <string>] [-SuppressRestart] [-Timeout <uint32>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-ReportServerSetupAction'
            MockParameterSetName   = 'Repair'
            # cSpell: disable-next
            MockExpectedParameters = '-Repair -AcceptLicensingTerms -MediaPath <string> [-ProductKey <string>] [-EditionUpgrade] [-Edition <string>] [-LogPath <string>] [-InstallFolder <string>] [-SuppressRestart] [-Timeout <uint32>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }
    }

    It 'Should have ConfirmImpact set to High' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockCmdletBinding = (Get-Command -Name 'Invoke-ReportServerSetupAction').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Invoke-ReportServerSetupAction'
            MockParameterName  = 'Edition'
            MockExpectedValues = @('Developer', 'Evaluation', 'ExpressAdvanced')
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }
    }

    It 'Should declare the expected output types' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockOutputTypes = @((Get-Command -Name 'Invoke-ReportServerSetupAction').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Int32') -IgnoreOrder
        }
    }

    Context 'When user is not elevated' {
        BeforeAll {
            # Mock Assert-ElevatedUser to throw the same error it would in a real scenario
            Mock -CommandName Assert-ElevatedUser -MockWith {
                $PSCmdlet.ThrowTerminatingError(
                    [System.Management.Automation.ErrorRecord]::new(
                        'This command must run in an elevated PowerShell session. (DRC0043)',
                        'UserNotElevated',
                        [System.Management.Automation.ErrorCategory]::InvalidOperation,
                        'Command parameters'
                    )
                )
            }

            # Create a valid executable file for the test
            New-Item -Path "$TestDrive/ssrs.exe" -ItemType File -Force | Out-Null

            InModuleScope -ScriptBlock {
                $script:mockDefaultParameters = @{
                    Install = $true
                    AcceptLicensingTerms = $true
                    MediaPath = "$TestDrive/ssrs.exe"
                    Force = $true
                }
            }
        }

        It 'Should throw a terminating error and not continue execution' {
            InModuleScope -ScriptBlock {
                # This test verifies the fix for issue #2070 where Assert-ElevatedUser
                # would throw an error but the function would continue executing
                $null = { Invoke-ReportServerSetupAction @mockDefaultParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage '*This command must run in an elevated PowerShell session*'
            }

            # Ensure Assert-ElevatedUser was called
            Should-Invoke -CommandName Assert-ElevatedUser -Exactly -Scope It -Times 1
        }
    }

    Context 'When passing no existent path to parameter MediaPath' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser

            InModuleScope -ScriptBlock {
                $script:mockDefaultParameters = @{
                    Install = $true
                    AcceptLicensingTerms = $true
                    # Invalid path to test error handling
                    MediaPath = $TestDrive
                    Force = $true
                }
            }
        }

        It 'Should throw an error when the MediaPath does not exist' {
            InModuleScope -ScriptBlock {
                $null = { Invoke-ReportServerSetupAction @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage "Cannot validate argument on parameter 'MediaPath'. The specified executable does not exist."
            }
        }
    }

    Context 'When passing no existent path to parameter InstallFolder' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser

            # Create the file "$TestDrive/ssrs.exe"
            New-Item -Path "$TestDrive/ssrs.exe" -ItemType File -Force | Out-Null

            InModuleScope -ScriptBlock {
                $script:mockDefaultParameters = @{
                    Install = $true
                    AcceptLicensingTerms = $true
                    MediaPath = "$TestDrive/ssrs.exe"
                    # Invalid path to test error handling
                    InstallFolder = "$TestDrive/MissingFolder2/SSRS"
                    Force = $true
                }
            }
        }

        It 'Should throw an error when the InstallFolder does not exist' {
            InModuleScope -ScriptBlock {
                $null = { Invoke-ReportServerSetupAction @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage "Cannot validate argument on parameter 'InstallFolder'. The parent of the specified install folder does not exist."
            }
        }
    }

    Context 'When setup action is ''Install''' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
        }

        Context 'When specifying only mandatory parameters' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                    }
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation 'FilePath'
                }

                It 'Should propagate the launch failure' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { Invoke-ReportServerSetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Setup failed to start'
                    }
                }
            }

            Context 'When setup returns exit code 1603' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 1603
                    } -RemoveParameterValidation 'FilePath'
                }

                It 'Should report the failed installation' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { Invoke-ReportServerSetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -FullyQualifiedErrorId 'IRS0001,Invoke-ReportServerSetupAction'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID=22222-00000-00000-00000-00000'
            }
            @{
                MockParameterName = 'Edition'
                MockParameterValue = 'Evaluation'
                MockExpectedRegEx = '\/Edition=Eval'
            }
            @{
                MockParameterName = 'LogPath'
                MockParameterValue = 'C:\Temp\Log.txt'
                MockExpectedRegEx = '\/log "C:\\Temp\\Log\.txt"'
            }
            @{
                MockParameterName = 'InstallFolder'
                MockParameterValue = 'C:\Program Files\ReportServer'
                MockExpectedRegEx = '\/InstallFolder="C:\\Program Files\\ReportServer"'
            }
            @{
                MockParameterName = 'SuppressRestart'
                MockParameterValue = $true
                MockExpectedRegEx = '\/norestart'
            }
        ) {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith {
                    return $true
                }

                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                    }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }
        }

        Context 'When specifying optional parameter EditionUpgrade' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'
            }

            It 'Should throw the correct error message when missing either parameter Edition or ProductKey' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                    }

                    $null = { Invoke-ReportServerSetupAction @installSqlDscServerParameters } |
                        Should-Throw -FullyQualifiedErrorId 'ARCP0002,Invoke-ReportServerSetupAction'
                }
            }

            It 'Should require the parameter Edition' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                        Edition = 'Evaluation'
                    }

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 1
                }
            }

            It 'Should require the parameter ProductKey' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                        ProductKey = '22222-00000-00000-00000-00000'
                    }

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When specifying sensitive parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'ProductKey' # cspell: disable-line
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID=\*{8}' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Write-Verbose
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                    }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }
            }

            It 'Should obfuscate the value in the verbose string' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    # Redirect all verbose stream to $null to ge no output from ShouldProcess.
                    Invoke-ReportServerSetupAction @installSqlDscServerParameters -Verbose 4> $null

                    $mockVerboseMessage = $script:localizedData.ReportServerSetupAction_SetupArguments

                    Should-Invoke -CommandName Write-Verbose -Exactly -ParameterFilter {
                        # Only test the command that output the string that should be tested.
                        $correctMessage = $Message -match $mockVerboseMessage

                        # Only test string if it is the correct verbose command
                        if ($correctMessage)
                        {
                            $Message | Should-MatchString -CaseSensitive $MockExpectedRegEx
                        }

                        # Return wether the correct command was called or not.
                        $correctMessage
                    } -Times 1 -Scope It
                }
            }
        }

        Context 'When path parameters contain environment variables' {
            BeforeAll {
                # Mock Test-Path to return $true for all paths in this context
                Mock -CommandName Test-Path -MockWith {
                    return $true
                }

                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                Mock -CommandName Format-Path -MockWith {
                    # Return expanded path for testing
                    return 'C:\Logs\Test\setup.log'
                } -ParameterFilter {
                    $Path -eq '%TEMP%\setup.log'
                }

                Mock -CommandName Format-Path -MockWith {
                    return 'C:\Program Files\ReportServer'
                } -ParameterFilter {
                    $Path -eq '%ProgramFiles%\ReportServer'
                }

                Mock -CommandName Format-Path -MockWith {
                    return 'C:\SqlMedia\setup.exe'
                } -ParameterFilter {
                    $Path -eq '%SystemDrive%\SqlMedia\setup.exe'
                }

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install              = $true
                        AcceptLicensingTerms = $true
                        MediaPath            = '%SystemDrive%\SqlMedia\setup.exe'
                        Force                = $true
                    }
                }
            }

            It 'Should call Format-Path for MediaPath parameter' {
                InModuleScope -ScriptBlock {
                    Invoke-ReportServerSetupAction @mockDefaultParameters

                    Should-Invoke -CommandName Format-Path -Exactly -ParameterFilter {
                        $Path -eq '%SystemDrive%\SqlMedia\setup.exe' -and
                        $EnsureDriveLetterRoot -eq $true -and
                        $NoTrailingDirectorySeparator -eq $true -and
                        $ExpandEnvironmentVariable -eq $true
                    } -Scope It -Times 1
                }
            }

            It 'Should call Format-Path for LogPath parameter when specified' {
                InModuleScope -ScriptBlock {
                    $installParameters = $mockDefaultParameters.Clone()
                    $installParameters.LogPath = '%TEMP%\setup.log'

                    Invoke-ReportServerSetupAction @installParameters

                    Should-Invoke -CommandName Format-Path -Exactly -ParameterFilter {
                        $Path -eq '%TEMP%\setup.log' -and
                        $EnsureDriveLetterRoot -eq $true -and
                        $NoTrailingDirectorySeparator -eq $true -and
                        $ExpandEnvironmentVariable -eq $true
                    } -Scope It -Times 1
                }
            }

            It 'Should call Format-Path for InstallFolder parameter when specified' {
                InModuleScope -ScriptBlock {
                    $installParameters = $mockDefaultParameters.Clone()
                    $installParameters.InstallFolder = '%ProgramFiles%\ReportServer'

                    Invoke-ReportServerSetupAction @installParameters

                    Should-Invoke -CommandName Format-Path -Exactly -ParameterFilter {
                        $Path -eq '%ProgramFiles%\ReportServer' -and
                        $EnsureDriveLetterRoot -eq $true -and
                        $NoTrailingDirectorySeparator -eq $true -and
                        $ExpandEnvironmentVariable -eq $true
                    } -Scope It -Times 1
                }
            }

            It 'Should pass the expanded path to Start-SqlSetupProcess for MediaPath' {
                InModuleScope -ScriptBlock {
                    Invoke-ReportServerSetupAction @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $FilePath -eq 'C:\SqlMedia\setup.exe'
                    } -Scope It -Times 1
                }
            }

            It 'Should pass the expanded path in ArgumentList for LogPath' {
                InModuleScope -ScriptBlock {
                    $installParameters = $mockDefaultParameters.Clone()
                    $installParameters.LogPath = '%TEMP%\setup.log'

                    Invoke-ReportServerSetupAction @installParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/log "C:\\Logs\\Test\\setup\.log"'

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }

            It 'Should pass the expanded path in ArgumentList for InstallFolder' {
                InModuleScope -ScriptBlock {
                    $installParameters = $mockDefaultParameters.Clone()
                    $installParameters.InstallFolder = '%ProgramFiles%\ReportServer'

                    Invoke-ReportServerSetupAction @installParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/InstallFolder="C:\\Program Files\\ReportServer"'

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }
        }
    }

    Context 'When setup action is ''Uninstall''' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
        }

        Context 'When specifying only mandatory parameters' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Uninstall = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms \/uninstall'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms \/uninstall'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'LogPath'
                MockParameterValue = 'C:\Temp\Log.txt'
                MockExpectedRegEx = '\/log "C:\\Temp\\Log\.txt"'
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Uninstall = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                    }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }
        }
    }

    Context 'When setup action is ''Repair''' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
        }

        Context 'When specifying only mandatory parameters' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms \/repair'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/quiet \/IAcceptLicenseTerms \/repair'

                            # Return $true if none of the above throw.
                            $true
                        } -Times 1 -Scope It
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        Invoke-ReportServerSetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID=22222-00000-00000-00000-00000'
            }
            @{
                MockParameterName = 'Edition'
                MockParameterValue = 'Evaluation'
                MockExpectedRegEx = '\/Edition=Eval'
            }
            @{
                MockParameterName = 'LogPath'
                MockParameterValue = 'C:\Temp\Log.txt'
                MockExpectedRegEx = '\/log "C:\\Temp\\Log\.txt"'
            }
            @{
                MockParameterName = 'InstallFolder'
                MockParameterValue = 'C:\Program Files\ReportServer'
                MockExpectedRegEx = '\/InstallFolder="C:\\Program Files\\ReportServer"'
            }
        ) {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith {
                    return $true
                }

                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                    }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }
        }

        Context 'When specifying optional parameter EditionUpgrade' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'
            }

            It 'Should throw the correct error message when missing either parameter Edition or ProductKey' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                    }

                    $null = { Invoke-ReportServerSetupAction @installSqlDscServerParameters } |
                        Should-Throw -FullyQualifiedErrorId 'ARCP0002,Invoke-ReportServerSetupAction'
                }
            }

            It 'Should require the parameter Edition' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                        Edition = 'Evaluation'
                    }

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 1
                }
            }

            It 'Should require the parameter ProductKey' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                        ProductKey = '22222-00000-00000-00000-00000'
                    }

                    Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When specifying sensitive parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'ProductKey' # cspell: disable-line
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID=\*{8}' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Write-Verbose
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                    }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }
            }

            It 'Should obfuscate the value in the verbose string' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    # Redirect all verbose stream to $null to ge no output from ShouldProcess.
                    Invoke-ReportServerSetupAction @installSqlDscServerParameters -Verbose 4> $null

                    $mockVerboseMessage = $script:localizedData.ReportServerSetupAction_SetupArguments

                    Should-Invoke -CommandName Write-Verbose -Exactly -ParameterFilter {
                        # Only test the command that output the string that should be tested.
                        $correctMessage = $Message -match $mockVerboseMessage

                        # Only test string if it is the correct verbose command
                        if ($correctMessage)
                        {
                            $Message | Should-MatchString -CaseSensitive $MockExpectedRegEx
                        }

                        # Return wether the correct command was called or not.
                        $correctMessage
                    } -Times 1 -Scope It
                }
            }
        }

        Context 'When using PassThru parameter' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 3010
                } -RemoveParameterValidation 'FilePath'
            }

            It 'Should return the correct exit code' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $installSqlDscServerParameters = @{
                        Repair = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia\setup.exe' # Added setup.exe to match the Test-Path mock
                        Force = $true
                        EditionUpgrade = $true
                        ProductKey = '22222-00000-00000-00000-00000'
                        PassThru = $true
                    }

                    $mockExitCode = Invoke-ReportServerSetupAction @installSqlDscServerParameters

                    $mockExitCode | Should-Be 3010
                    $mockExitCode | Should-HaveType ([System.Int32])

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 1
                }
            }
        }
    }
}
