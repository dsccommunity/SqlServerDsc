[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Update-SqlDscServer' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Update-SqlDscServer').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Update-SqlDscServer'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-UpdateSource] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-ProductKey] <string>] [[-BrowserSvcStartupType] <string>] [[-FTUpgradeOption] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-FailoverClusterRollOwnership] <ushort>] [[-Timeout] <uint>] -AcceptLicensingTerms [-Enu] [-UpdateEnabled] [-AllowUpgradeForSSRSSharePointMode] [-AllowDqRemoval] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Update-SqlDscServer'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-UpdateSource] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-ProductKey] <string>] [[-BrowserSvcStartupType] <string>] [[-FTUpgradeOption] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-FailoverClusterRollOwnership] <uint16>] [[-Timeout] <uint32>] -AcceptLicensingTerms [-Enu] [-UpdateEnabled] [-AllowUpgradeForSSRSSharePointMode] [-AllowDqRemoval] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Update-SqlDscServer').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Update-SqlDscServer'
            MockParameterName  = 'BrowserSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Update-SqlDscServer'
            MockParameterName  = 'FTUpgradeOption'
            MockExpectedValues = @('Rebuild', 'Reset', 'Import')
        }
        @{
            MockCommandName    = 'Update-SqlDscServer'
            MockParameterName  = 'ISSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Update-SqlDscServer'
            MockParameterName = 'FailoverClusterRollOwnership'
            MockMinimum       = 0
            MockMaximum       = 2
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
    }

    Context 'When setup action is ''Upgrade''' {
        BeforeAll {
            Mock -CommandName Assert-SetupActionProperties
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Test-Path -ParameterFilter {
                $Path -match 'setup\.exe'
            } -MockWith {
                return $true
            }
        }

        Context 'When specifying only mandatory parameters' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'MSSQLSERVER'
                    ErrorAction          = 'Stop'
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation 'FilePath'
                }

                It 'Should propagate the launch failure' {
                    $null = { Update-SqlDscServer -Force @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Update-SqlDscServer -Confirm:$false -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Upgrade'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="MSSQLSERVER"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Update-SqlDscServer -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Upgrade'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Update-SqlDscServer -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName  = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/ENU\s*'
            }
            @{
                MockParameterName  = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/UPDATEENABLED=True'
            }
            @{
                MockParameterName  = 'UpdateSource'
                MockParameterValue = 'C:\Updates'
                MockExpectedRegEx  = '\/UPDATESOURCE="C:\\Updates"'
            }
            @{
                MockParameterName  = 'InstanceDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx  = '\/INSTANCEDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstanceId'
                MockParameterValue = 'INSTANCE'
                MockExpectedRegEx  = '\/INSTANCEID="INSTANCE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ProductKey'
                MockParameterValue = '12345-12345-12345-12345-12345'
                MockExpectedRegEx  = '\/PID="12345-12345-12345-12345-12345"'
            }
            @{
                MockParameterName  = 'BrowserSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/BROWSERSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FTUpgradeOption'
                MockParameterValue = 'Rebuild'
                MockExpectedRegEx  = '\/FTUPGRADEOPTION="Rebuild"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/ISSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AllowUpgradeForSSRSSharePointMode'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/ALLOWUPGRADEFORSSRSSHAREPOINTMODE\b' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AllowDqRemoval'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/IACCEPTDQUNINSTALL\b' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FailoverClusterRollOwnership'
                MockParameterValue = 1
                MockExpectedRegEx  = '\/FAILOVERCLUSTERROLLOWNERSHIP=1' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ProductCoveredBySA'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/PRODUCTCOVEREDBYSA\b' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'
            }

            BeforeEach {
                $updateSqlDscServerParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'MSSQLSERVER'
                    Force                = $true
                }
            }

            It 'Should call the mock with the correct argument string' {
                $updateSqlDscServerParameters.$MockParameterName = $MockParameterValue

                Update-SqlDscServer @updateSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }

        Context 'When specifying optional parameter Timeout' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'
            }

            It 'Should call the mock with the correct Timeout value' {
                $updateSqlDscServerParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'MSSQLSERVER'
                    Timeout              = 3600
                    Force                = $true
                }

                Update-SqlDscServer @updateSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $Timeout -eq 3600
                } -Scope It -Times 1
            }
        }
    }
}
