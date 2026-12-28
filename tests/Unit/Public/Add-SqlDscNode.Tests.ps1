[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Add-SqlDscNode' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Add-SqlDscNode').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Add-SqlDscNode'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-UpdateSource] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <ushort>] [[-PBEndPortRange] <ushort>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [-FailoverClusterIPAddresses] <string[]> [[-Timeout] <uint>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Add-SqlDscNode'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-UpdateSource] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <uint16>] [[-PBEndPortRange] <uint16>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [-FailoverClusterIPAddresses] <string[]> [[-Timeout] <uint32>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Add-SqlDscNode').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Add-SqlDscNode'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Add-SqlDscNode'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    Context 'When setup action is ''AddNode''' {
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
                    AcceptLicensingTerms       = $true
                    MediaPath                  = '\SqlMedia'
                    InstanceName               = 'INSTANCE'
                    FailoverClusterIPAddresses = @(
                        'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                        'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                        'IPv6;DHCP;ClusterNetwork3'
                        'IPv4;DHCP;ClusterNetwork4'
                    )
                    ErrorAction                = 'Stop'
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation 'FilePath'
                }

                It 'Should propagate the launch failure' {
                    $null = { Add-SqlDscNode -Force @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Add-SqlDscNode -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=AddNode'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Add-SqlDscNode -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=AddNode'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Add-SqlDscNode -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $addSqlDscNodeParameters = @{
                    AcceptLicensingTerms       = $true
                    MediaPath                  = '\SqlMedia'
                    InstanceName               = 'INSTANCE'
                    FailoverClusterIPAddresses = @(
                        'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                        'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                        'IPv6;DHCP;ClusterNetwork3'
                        'IPv4;DHCP;ClusterNetwork4'
                    )
                    Force                      = $true
                    PBStartPortRange           = 16450
                    PBEndPortRange             = 16460
                }
            }

            It 'Should call the mock with the correct argument string' {
                Add-SqlDscNode @addSqlDscNodeParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                    # Return $true if none of the above throw.
                    $true
                } -Times 1 -Scope It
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
                MockExpectedRegEx  = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName  = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx  = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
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
                MockParameterName  = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx  = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName  = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AsSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx  = '\/ASSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx  = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx  = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx  = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ConfirmIPDependencyChange'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/CONFIRMIPDEPENDENCYCHANGE=1' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    AcceptLicensingTerms       = $true
                    MediaPath                  = '\SqlMedia'
                    InstanceName               = 'INSTANCE'
                    FailoverClusterIPAddresses = @(
                        'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                        'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                        'IPv6;DHCP;ClusterNetwork3'
                        'IPv4;DHCP;ClusterNetwork4'
                    )
                    Force                      = $true
                    ErrorAction                = 'Stop'
                }
            }

            BeforeEach {
                $addSqlDscNodeParameters = $mockDefaultParameters.Clone()
            }

            It 'Should call the mock with the correct argument string' {
                $addSqlDscNodeParameters.$MockParameterName = $MockParameterValue

                Add-SqlDscNode @addSqlDscNodeParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Times 1 -Scope It
            }
        }
    }
}
