[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Install-SqlDscFailoverCluster' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Install-SqlDscFailoverCluster').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Install-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [-Features] <string[]> [-InstallSqlDataDir] <string> [-SqlSysAdminAccounts] <string[]> [-FailoverClusterNetworkName] <string> [-FailoverClusterIPAddresses] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <ushort>] [[-PBEndPortRange] <ushort>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASBackupDir] <string>] [[-ASCollation] <string>] [[-ASConfigDir] <string>] [[-ASDataDir] <string>] [[-ASLogDir] <string>] [[-ASTempDir] <string>] [[-ASServerMode] <string>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-ASSvcStartupType] <string>] [[-ASSysAdminAccounts] <string[]>] [[-SqlBackupDir] <string>] [[-SecurityMode] <string>] [[-SAPwd] <securestring>] [[-SqlCollation] <string>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-SqlSvcStartupType] <string>] [[-SqlTempDbDir] <string>] [[-SqlTempDbLogDir] <string>] [[-SqlTempDbFileCount] <ushort>] [[-SqlTempDbFileSize] <ushort>] [[-SqlTempDbFileGrowth] <ushort>] [[-SqlTempDbLogFileSize] <ushort>] [[-SqlTempDbLogFileGrowth] <ushort>] [[-SqlUserDbDir] <string>] [[-SqlUserDbLogDir] <string>] [[-FileStreamLevel] <ushort>] [[-FileStreamShareName] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [[-RSSvcStartupType] <string>] [[-FailoverClusterGroup] <string>] [[-FailoverClusterDisks] <string[]>] [[-SkipRules] <string[]>] [[-Timeout] <uint>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ASProviderMSOLAP] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Install-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [-Features] <string[]> [-InstallSqlDataDir] <string> [-SqlSysAdminAccounts] <string[]> [-FailoverClusterNetworkName] <string> [-FailoverClusterIPAddresses] <string[]> [[-UpdateSource] <string>] [[-InstallSharedDir] <string>] [[-InstallSharedWowDir] <string>] [[-InstanceDir] <string>] [[-InstanceId] <string>] [[-PBEngSvcAccount] <string>] [[-PBEngSvcPassword] <securestring>] [[-PBEngSvcStartupType] <string>] [[-PBStartPortRange] <uint16>] [[-PBEndPortRange] <uint16>] [[-ProductKey] <string>] [[-AgtSvcAccount] <string>] [[-AgtSvcPassword] <securestring>] [[-ASBackupDir] <string>] [[-ASCollation] <string>] [[-ASConfigDir] <string>] [[-ASDataDir] <string>] [[-ASLogDir] <string>] [[-ASTempDir] <string>] [[-ASServerMode] <string>] [[-ASSvcAccount] <string>] [[-ASSvcPassword] <securestring>] [[-ASSvcStartupType] <string>] [[-ASSysAdminAccounts] <string[]>] [[-SqlBackupDir] <string>] [[-SecurityMode] <string>] [[-SAPwd] <securestring>] [[-SqlCollation] <string>] [[-SqlSvcAccount] <string>] [[-SqlSvcPassword] <securestring>] [[-SqlSvcStartupType] <string>] [[-SqlTempDbDir] <string>] [[-SqlTempDbLogDir] <string>] [[-SqlTempDbFileCount] <uint16>] [[-SqlTempDbFileSize] <uint16>] [[-SqlTempDbFileGrowth] <uint16>] [[-SqlTempDbLogFileSize] <uint16>] [[-SqlTempDbLogFileGrowth] <uint16>] [[-SqlUserDbDir] <string>] [[-SqlUserDbLogDir] <string>] [[-FileStreamLevel] <uint16>] [[-FileStreamShareName] <string>] [[-ISSvcAccount] <string>] [[-ISSvcPassword] <securestring>] [[-ISSvcStartupType] <string>] [[-RsInstallMode] <string>] [[-RSSvcAccount] <string>] [[-RSSvcPassword] <securestring>] [[-RSSvcStartupType] <string>] [[-FailoverClusterGroup] <string>] [[-FailoverClusterDisks] <string[]>] [[-SkipRules] <string[]>] [[-Timeout] <uint32>] -AcceptLicensingTerms [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-PBScaleOut] [-ASProviderMSOLAP] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Install-SqlDscFailoverCluster').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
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
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'ASServerMode'
            MockExpectedValues = @('Multidimensional', 'PowerPivot', 'Tabular')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'ASSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'SecurityMode'
            MockExpectedValues = @('SQL')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'SqlSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'ISSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
        @{
            MockCommandName    = 'Install-SqlDscFailoverCluster'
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
            MockCommandName   = 'Install-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Install-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Install-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbLogFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Install-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbLogFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Install-SqlDscFailoverCluster'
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

    Context 'When setup action is ''InstallFailoverCluster''' {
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
                    AcceptLicensingTerms         = $true
                    MediaPath                    = '\SqlMedia'
                    InstanceName                 = 'MSSQLSERVER'
                    Features                     = 'SQLENGINE'
                    InstallSqlDataDir            = 'C:\Program Files\Microsoft SQL Server'
                    SqlSysAdminAccounts          = 'DOMAIN\User', 'DOMAIN\SQLAdmins'
                    FailoverClusterNetworkName   = 'TestCluster01A'
                    FailoverClusterIPAddresses   = 'IPv4;192.168.0.46;ClusterNetwork1;255.255.255.0'
                    Force                        = $true
                    ErrorAction                  = 'Stop'
                }
            }

            Context 'When setup cannot start' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        throw 'Setup failed to start'
                    } -RemoveParameterValidation 'FilePath'
                }

                It 'Should propagate the launch failure' {
                    $null = { Install-SqlDscFailoverCluster @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscFailoverCluster -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=InstallFailoverCluster'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="MSSQLSERVER"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "DOMAIN\\SQLAdmins"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TestCluster01A"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERIPADDRESSES="IPv4;192.168.0.46;ClusterNetwork1;255.255.255.0"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscFailoverCluster @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=InstallFailoverCluster'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="MSSQLSERVER"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscFailoverCluster -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameters' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    AcceptLicensingTerms         = $true
                    MediaPath                    = '\SqlMedia'
                    InstanceName                 = 'MSSQLSERVER'
                    Features                     = 'SQLENGINE'
                    InstallSqlDataDir            = 'C:\Program Files\Microsoft SQL Server'
                    SqlSysAdminAccounts          = 'DOMAIN\User'
                    FailoverClusterNetworkName   = 'TestCluster01A'
                    FailoverClusterIPAddresses   = 'IPv4;192.168.0.46;ClusterNetwork1;255.255.255.0'
                    FailoverClusterGroup         = 'SQL Server (MSSQLSERVER)'
                    FailoverClusterDisks         = 'SysData', 'UserData', 'UserLogs'
                    Force                        = $true
                    ErrorAction                  = 'Stop'
                }
            }

            It 'Should call the mock with the correct argument string' {
                Install-SqlDscFailoverCluster @mockDefaultParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=InstallFailoverCluster'
                    $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERGROUP="SQL Server \(MSSQLSERVER\)"' # cspell: disable-line
                    $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERDISKS="SysData;UserData;UserLogs"' # cspell: disable-line

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }
    }
}
