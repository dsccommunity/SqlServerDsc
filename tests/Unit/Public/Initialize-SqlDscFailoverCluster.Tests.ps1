[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Initialize-SqlDscFailoverCluster' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Initialize-SqlDscFailoverCluster').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Initialize-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [-Features] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <ushort>] [[-PBEndPortRange] <ushort>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-FileStreamLevel] <ushort>] [[-FileStreamShareName] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [[-RSSvcStartupType] <string>] [[-Timeout] <uint>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Initialize-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [-Features] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <uint16>] [[-PBEndPortRange] <uint16>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-FileStreamLevel] <uint16>] [[-FileStreamShareName] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [[-RSSvcStartupType] <string>] [[-Timeout] <uint32>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Initialize-SqlDscFailoverCluster').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Initialize-SqlDscFailoverCluster'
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
            MockCommandName    = 'Initialize-SqlDscFailoverCluster'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Initialize-SqlDscFailoverCluster'
            MockParameterName  = 'ISSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Initialize-SqlDscFailoverCluster'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
        @{
            MockCommandName    = 'Initialize-SqlDscFailoverCluster'
            MockParameterName  = 'RSSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Initialize-SqlDscFailoverCluster'
            MockParameterName = 'FileStreamLevel'
            MockMinimum       = 0
            MockMaximum       = 3
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
    }

    Context 'When setup action is ''PrepareFailoverCluster''' {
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
                    Features             = 'SQLENGINE'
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
                    $null = { Initialize-SqlDscFailoverCluster @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscFailoverCluster -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareFailoverCluster'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="MSSQLSERVER"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscFailoverCluster @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareFailoverCluster'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Initialize-SqlDscFailoverCluster -WhatIf @mockDefaultParameters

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
                MockParameterName  = 'ProductKey'
                MockParameterValue = '12345-12345-12345-12345-12345'
                MockExpectedRegEx  = '\/PID="12345-12345-12345-12345-12345"'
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
                MockParameterName  = 'ASSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/ASSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/SQLSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx  = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FileStreamShareName'
                MockParameterValue = 'MyShare'
                MockExpectedRegEx  = '\/FILESTREAMSHARENAME="MyShare"' # cspell: disable-line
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
                MockParameterName  = 'RsInstallMode'
                MockParameterValue = 'DefaultNativeMode'
                MockExpectedRegEx  = '\/RSINSTALLMODE="DefaultNativeMode"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RSSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/RSSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RSSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/RSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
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

                $initializeSqlDscFailoverClusterParameters = @{
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'MSSQLSERVER'
                    Features             = 'SQLENGINE'
                    Force                = $true
                }
            }

            It 'Should call the mock with the correct argument string' {
                $initializeSqlDscFailoverClusterParameters.$MockParameterName = $MockParameterValue

                Initialize-SqlDscFailoverCluster @initializeSqlDscFailoverClusterParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }
    }
}
