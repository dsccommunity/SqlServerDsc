[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Initialize-SqlDscImage' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Initialize-SqlDscImage').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Initialize-SqlDscImage'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-Features] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <ushort>] [[-PBEndPortRange] <ushort>] [[-Timeout] <uint>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Initialize-SqlDscImage'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-Features] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <uint16>] [[-PBEndPortRange] <uint16>] [[-Timeout] <uint32>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Initialize-SqlDscImage').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Initialize-SqlDscImage'
            MockParameterName  = 'Features'
            MockExpectedValues = @(
                'SQL'
                'SQLEngine'
                'Replication'
                'FullText'
                'DQ'
                'PolyBase'
                'PolyBaseCore'
                'PolyBaseJava'
                'AdvancedAnalytics'
                'SQL_INST_MR'
                'SQL_INST_MPY'
                'SQL_INST_JAVA'
                'AS'
                'RS'
                'RS_SHP'
                'RS_SHPWFE'
                'DQC'
                'IS'
                'IS_Master'
                'IS_Worker'
                'MDS'
                'SQL_SHARED_MPY'
                'SQL_SHARED_MR'
                'Tools'
                'BC'
                'Conn'
                'DREPLAY_CTLR'
                'DREPLAY_CLT'
                'SNAC_SDK'
                'SDK'
                'LocalDB'
                'AZUREEXTENSION'
            )
        }
        @{
            MockCommandName    = 'Initialize-SqlDscImage'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    Context 'When setup action is ''PrepareImage''' {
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
                    Features             = 'SQLENGINE'
                    InstanceId           = 'MSSQLSERVER'
                    Force                = $true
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
                    $null = { Initialize-SqlDscImage @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscImage -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareImage'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCEID="MSSQLSERVER"'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscImage @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareImage'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscImage -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockInitializeSqlDscImageParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    Features             = 'SQLENGINE'
                    InstanceId           = 'MSSQLSERVER'
                    Force                = $true
                    PBStartPortRange     = 16450
                    PBEndPortRange       = 16460
                }
            }

            It 'Should call the mock with the correct argument string' {
                Initialize-SqlDscImage @mockInitializeSqlDscImageParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive '\/PBPORTRANGE=16450-16460' # cspell: disable-line

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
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
                MockParameterName  = 'InstallSharedDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx  = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstallSharedWowDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx  = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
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
                MockParameterName  = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName  = 'IAcknowledgeEntCalLimits'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/IACKNOWLEDGEENTCALLIMITS=True' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'
            }

            BeforeEach {
                $mockInitializeSqlDscImageParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    Features             = 'SQLENGINE'
                    InstanceId           = 'MSSQLSERVER'
                    Force                = $true
                }
            }

            It 'Should call the mock with the correct argument string' {
                $mockInitializeSqlDscImageParameters.$MockParameterName = $MockParameterValue

                Initialize-SqlDscImage @mockInitializeSqlDscImageParameters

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
                $mockInitializeSqlDscImageParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    Features             = 'SQLENGINE'
                    InstanceId           = 'MSSQLSERVER'
                    Timeout              = 3600
                    Force                = $true
                }

                Initialize-SqlDscImage @mockInitializeSqlDscImageParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $Timeout -eq 3600
                } -Scope It -Times 1
            }
        }
    }
}
