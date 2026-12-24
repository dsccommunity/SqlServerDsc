[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Install-SqlDscServer' -Tag 'Public' {
    It 'Should have exactly four parameter sets' {
        (Get-Command -Name 'Install-SqlDscServer').ParameterSets.Count | Should-Be 4
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <ushort>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint>] [-SqlMaxMemory <uint>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'InstallRole'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -Role <string> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-InstanceName <string>] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-Features <string[]>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-FarmAccount <string>] [-FarmPassword <securestring>] [-Passphrase <securestring>] [-FarmAdminiPort <ushort>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-AddCurrentUserAsSqlAdmin] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <ushort>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint>] [-SqlMaxMemory <uint>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'InstallAzureArcAgent'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -AzureSubscriptionId <string> -AzureResourceGroup <string> -AzureRegion <string> -AzureTenantId <string> -AzureServicePrincipal <string> -AzureServicePrincipalSecret <securestring> [-AzureArcProxy <string>] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'UsingConfigurationFile'
            # cSpell: disable-next
            MockExpectedParameters = '-ConfigurationFile <string> -MediaPath <string> [-AgtSvcPassword <securestring>] [-ASSvcPassword <securestring>] [-SqlSvcPassword <securestring>] [-ISSvcPassword <securestring>] [-RSSvcPassword <securestring>] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <uint16>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint32>] [-SqlMaxMemory <uint32>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'InstallRole'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -Role <string> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-InstanceName <string>] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-Features <string[]>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-FarmAccount <string>] [-FarmPassword <securestring>] [-Passphrase <securestring>] [-FarmAdminiPort <uint16>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-AddCurrentUserAsSqlAdmin] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <uint16>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint32>] [-SqlMaxMemory <uint32>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'InstallAzureArcAgent'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -AzureSubscriptionId <string> -AzureResourceGroup <string> -AzureRegion <string> -AzureTenantId <string> -AzureServicePrincipal <string> -AzureServicePrincipalSecret <securestring> [-AzureArcProxy <string>] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Install-SqlDscServer'
            MockParameterSetName   = 'UsingConfigurationFile'
            # cSpell: disable-next
            MockExpectedParameters = '-ConfigurationFile <string> -MediaPath <string> [-AgtSvcPassword <securestring>] [-ASSvcPassword <securestring>] [-SqlSvcPassword <securestring>] [-ISSvcPassword <securestring>] [-RSSvcPassword <securestring>] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Install-SqlDscServer').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Install-SqlDscServer'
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
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'Role'
            MockExpectedValues = @('ALLFeatures_WithDefaults', 'SPI_AS_NewFarm', 'SPI_AS_ExistingFarm')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'PBDMSSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'AgtSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'ASServerMode'
            MockExpectedValues = @('Multidimensional', 'PowerPivot', 'Tabular')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'ASSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'BrowserSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'SecurityMode'
            MockExpectedValues = @('SQL')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'SqlSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'ISSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
        @{
            MockCommandName    = 'Install-SqlDscServer'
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
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'FarmAdminiPort'
            MockMinimum       = 0
            MockMaximum       = 65536
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlTempDbFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlTempDbFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlTempDbLogFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlTempDbLogFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlMaxDop'
            MockMinimum       = 0
            MockMaximum       = 32767
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlMinMemory'
            MockMinimum       = 0
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
            MockParameterName = 'SqlMaxMemory'
            MockMinimum       = 0
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'Install-SqlDscServer'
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

    Context 'When setup action is ''Install''' {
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
                    Install              = $true
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'INSTANCE'
                    # Intentionally using both upper- and lower-case.
                    Features             = 'SqlEngine', 'AZUREEXTENSION' # cspell: disable-line
                    SqlSysAdminAccounts  = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                    ErrorAction          = 'Stop'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE,AZUREEXTENSION' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE,AZUREEXTENSION' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $installSqlDscServerParameters = @{
                    Install              = $true
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'INSTANCE'
                    # Intentionally using both upper- and lower-case in the value.
                    Features             = 'SqlEngine'
                    SqlSysAdminAccounts  = 'DOMAIN\User'
                    Force                = $true
                    PBStartPortRange     = 16450
                    PBEndPortRange       = 16460
                    ErrorAction          = 'Stop'
                }
            }

            It 'Should call the mock with the correct argument string' {
                Install-SqlDscServer @installSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName  = 'SuppressPrivacyStatementNotice'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/SUPPRESSPRIVACYSTATEMENTNOTICE\s*' # cspell: disable-line
            }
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
                MockParameterName  = 'InstallSharedDir'
                # This value intentionally ends with a backslash to test so that it is removed.
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\'
                MockExpectedRegEx  = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstallSharedWOWDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx  = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstanceDir'
                <#
                    This value intentionally has 'D:\' to validate that the backslash
                    is not removed and that the argument is passed without double-quotes.
                #>
                MockParameterValue = 'D:\'
                MockExpectedRegEx  = '\/INSTANCEDIR=D:\\' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx  = '\/INSTANCEID="Instance"' # cspell: disable-line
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
                MockParameterName  = 'PBDMSSvcAccount' # cspell: disable-line
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx  = '\/PBDMSSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'PBDMSSvcPassword' # cspell: disable-line
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/PBDMSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'PBDMSSvcStartupType' # cspell: disable-line
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/PBDMSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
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
                MockParameterName  = 'AgtSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/AGTSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASBackupDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Backup'
                MockExpectedRegEx  = '\/ASBACKUPDIR="C:\\MSOLAP13\.INST2016\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASConfigDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Config'
                MockExpectedRegEx  = '\/ASCONFIGDIR="C:\\MSOLAP13\.INST2016\\Config"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASDataDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Data'
                MockExpectedRegEx  = '\/ASDATADIR="C:\\MSOLAP13\.INST2016\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASLogDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Log'
                MockExpectedRegEx  = '\/ASLOGDIR="C:\\MSOLAP13\.INST2016\\Log"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASTempDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Temp'
                MockExpectedRegEx  = '\/ASTEMPDIR="C:\\MSOLAP13\.INST2016\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASCollation'
                MockParameterValue = 'latin1_general_100'
                MockExpectedRegEx  = '\/ASCOLLATION="latin1_general_100"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASServerMode'
                MockParameterValue = 'Multidimensional'
                MockExpectedRegEx  = '\/ASSERVERMODE=MULTIDIMENSIONAL' # cspell: disable-line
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
                MockParameterName  = 'AsSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/ASSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASSysAdminAccounts'
                MockParameterValue = 'COMPANY\SQL Administrators', 'LocalUser'
                MockExpectedRegEx  = '\/ASSYSADMINACCOUNTS="COMPANY\\SQL Administrators" "LocalUser"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ASProviderMSOLAP'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/ASPROVIDERMSOLAP=1' # cspell: disable-line
            }
            @{
                MockParameterName  = 'BrowserSvcStartupType'
                MockParameterValue = 'Manual'
                MockExpectedRegEx  = '\/BROWSERSVCSTARTUPTYPE="Manual"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'EnableRanU'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/ENABLERANU' # cspell: disable-line
            }
            @{
                MockParameterName  = 'InstallSqlDataDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx  = '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlBackupDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Backup'
                MockExpectedRegEx  = '\/SQLBACKUPDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx  = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx  = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlUserDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx  = '\/SQLUSERDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlUserDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx  = '\/SQLUSERDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SecurityMode'
                MockParameterValue = 'SQL'
                MockExpectedRegEx  = '\/SECURITYMODE="SQL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx  = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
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
                MockParameterName  = 'SqlSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/SQLSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx  = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx  = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx  = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx  = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx  = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcInstantFileInit'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/SQLSVCINSTANTFILEINIT=True' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlMaxDop'
                MockParameterValue = 8
                MockExpectedRegEx  = '\/SQLMAXDOP=8' # cspell: disable-line
            }
            @{
                MockParameterName  = 'UseSqlRecommendedMemoryLimits'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/USESQLRECOMMENDEDMEMORYLIMITS' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlMinMemory'
                MockParameterValue = 1000
                MockExpectedRegEx  = '\/SQLMINMEMORY=1000' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlMaxMemory'
                MockParameterValue = 2147483647
                MockExpectedRegEx  = '\/SQLMAXMEMORY=2147483647' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx  = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FileStreamShareName'
                MockParameterValue = 'ShareName'
                MockExpectedRegEx  = '\/FILESTREAMSHARENAME="ShareName"' # cspell: disable-line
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
                MockParameterName  = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx  = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'NpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/NPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName  = 'TcpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/TCPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx  = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RSSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx  = '\/RSSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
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
                # Argument is reserved for future use, see SQL Server documentation.
                MockParameterName  = 'MPYCacheDirectory'
                MockParameterValue = 'C:\Temp'
                MockExpectedRegEx  = '\/MPYCACHEDIRECTORY="C:\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'MRCacheDirectory'
                MockParameterValue = 'C:\Temp'
                MockExpectedRegEx  = '\/MRCACHEDIRECTORY="C:\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlInstJava'
                MockParameterValue = $true
                MockExpectedRegEx  = '\/SQL_INST_JAVA' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlJavaDir'
                MockParameterValue = 'C:\Java'
                MockExpectedRegEx  = '\/SQLJAVADIR="C:\\Java"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureSubscriptionId'
                MockParameterValue = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                MockExpectedRegEx  = '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureResourceGroup'
                MockParameterValue = 'MyResourceGroup'
                MockExpectedRegEx  = '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureRegion'
                MockParameterValue = 'West-US'
                MockExpectedRegEx  = '\/AZUREREGION="West-US"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureTenantId'
                MockParameterValue = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                MockExpectedRegEx  = '\/AZURETENANTID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureServicePrincipal'
                MockParameterValue = 'MyServicePrincipal'
                MockExpectedRegEx  = '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureServicePrincipalSecret'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AzureArcProxy'
                MockParameterValue = 'proxy.company.local'
                MockExpectedRegEx  = '\/AZUREARCPROXY="proxy\.company\.local"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SkipRules'
                MockParameterValue = 'Cluster_VerifyForErrors'
                MockExpectedRegEx  = '\/SKIPRULES="Cluster_VerifyForErrors"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    Install              = $true
                    AcceptLicensingTerms = $true
                    MediaPath            = '\SqlMedia'
                    InstanceName         = 'INSTANCE'
                    # Intentionally using both upper- and lower-case in the value.
                    Features             = 'SqlEngine'
                    SqlSysAdminAccounts  = 'DOMAIN\User'
                    Force                = $true
                    ErrorAction          = 'Stop'
                }
            }

            BeforeEach {
                $installSqlDscServerParameters = $mockDefaultParameters.Clone()
            }

            It 'Should call the mock with the correct argument string' {
                $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                Install-SqlDscServer @installSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When installing with setup validation enabled' {
        BeforeAll {
            $mediaPath = Join-Path -Path $TestDrive -ChildPath 'SqlMedia'
            $null = New-Item -Path $mediaPath -ItemType Directory
            $null = New-Item -Path $mediaPath -Name 'setup.exe' -ItemType File

            $invalidMediaPath = Join-Path -Path $TestDrive -ChildPath 'InvalidMedia'
            $null = New-Item -Path $invalidMediaPath -ItemType Directory
            $null = New-Item -Path $invalidMediaPath -Name 'setup.exe' -ItemType Directory

            $defaultSetupParameters = @{
                Install              = $true
                AcceptLicensingTerms = $true
                MediaPath            = $mediaPath
                InstanceName         = 'INSTANCE'
                Features             = @('SqlEngine')
                SqlSysAdminAccounts  = @('DOMAIN\User')
                Force                = $true
            }

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Start-SqlSetupProcess -MockWith { return 0 }
        }

        BeforeDiscovery {
            $validationFailures = @(
                @{
                    Failure = 'conflicting memory options'
                    ErrorId = 'Parameters'
                    Options = @{ UseSqlRecommendedMemoryLimits = $true; SqlMinMemory = 100 }
                }
                @{
                    Failure = 'a missing required administrator account for Analysis Services'
                    ErrorId = 'ARCP0001'
                    Options = @{ Features = @('SqlEngine', 'AS') }
                }
                @{
                    Failure = 'a feature unsupported by the media version before parameter validation'
                    ErrorId = 'AF0001'
                    Options = @{
                        Features                      = @('SqlEngine', 'RS')
                        UseSqlRecommendedMemoryLimits = $true
                        SqlMinMemory                  = 100
                    }
                }
                @{
                    Failure = 'denied elevation'
                    ErrorId = 'UserNotElevated'
                    Options = @{}
                }
                @{
                    Failure = 'missing setup media'
                    ErrorId = 'ParameterArgumentValidationError'
                    Options = @{}
                }
                @{
                    Failure = 'a media version read failure'
                    ErrorId = 'GFV0001'
                    Options = @{}
                }
            )
        }

        Context 'When validation detects <Failure>' -ForEach $validationFailures {
            BeforeAll {
                $setupParameters = $defaultSetupParameters.Clone()

                foreach ($option in $Options.Keys)
                {
                    $setupParameters[$option] = $Options[$option]
                }

                if ($ErrorId -ne 'GFV0001')
                {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return [PSCustomObject] @{ ProductVersion = '16.0.1000.6' }
                    }
                }

                switch ($ErrorId)
                {
                    'UserNotElevated'
                    {
                        Mock -CommandName Assert-ElevatedUser -MockWith {
                            throw [System.Management.Automation.ErrorRecord]::new(
                                [System.InvalidOperationException]::new('Elevation is required.'),
                                'UserNotElevated',
                                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                                'Command parameters'
                            )
                        }
                    }
                    'ParameterArgumentValidationError'
                    {
                        $setupParameters.MediaPath = Join-Path -Path $TestDrive -ChildPath 'MissingMedia'
                    }
                    'GFV0001'
                    {
                        $setupParameters.MediaPath = $invalidMediaPath
                    }
                }
            }

            It 'Should let the caller catch the original error with ErrorAction Stop' {
                $setupError = $null
                $setupOutput = [System.Collections.Generic.List[object]]::new()

                try
                {
                    Install-SqlDscServer @setupParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $setupOutput.Add($_) }
                }
                catch
                {
                    $setupError = $_
                }

                $setupError.FullyQualifiedErrorId.Split(',')[0] | Should-Be $ErrorId
                $setupOutput.Count | Should-Be 0
                Should-NotInvoke -CommandName Start-SqlSetupProcess
            }
        }

        Context 'When setup cannot start' {
            BeforeAll {
                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject] @{ ProductVersion = '16.0.1000.6' }
                }
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    & {
                        [CmdletBinding()]
                        param ()

                        $launchError = [System.Management.Automation.ErrorRecord]::new(
                            [System.IO.IOException]::new('Setup failed to start.'),
                            'SetupLaunchFailed',
                            [System.Management.Automation.ErrorCategory]::OpenError,
                            $null
                        )

                        $PSCmdlet.ThrowTerminatingError($launchError)
                    }
                }
            }

            It 'Should let a typed catch handle the launch error with ErrorAction Stop' {
                $setupError = $null
                $setupOutput = [System.Collections.Generic.List[object]]::new()

                try
                {
                    Install-SqlDscServer @defaultSetupParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $setupOutput.Add($_) }
                }
                catch [System.IO.IOException]
                {
                    $setupError = $_
                }

                $setupError.FullyQualifiedErrorId | Should-Be 'SetupLaunchFailed,Install-SqlDscServer'
                $setupError.Exception.Message | Should-Be 'Setup failed to start.'
                $setupOutput.Count | Should-Be 0
                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
            }
        }

        Context 'When setup completes' {
            BeforeAll {
                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject] @{ ProductVersion = '16.0.1000.6' }
                }
            }

            It 'Should return no output after a successful installation' {
                $result = @(Install-SqlDscServer @defaultSetupParameters -ErrorAction 'Stop')

                $result.Count | Should-Be 0
                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
            }

            Context 'When a reboot is required' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith { return 3010 }
                }

                It 'Should warn about the required reboot and return no output' {
                    $expectedWarning = InModuleScope -ScriptBlock {
                        '{0} {1}' -f ($script:localizedData.SetupAction_SetupExitMessage -f 3010),
                            $script:localizedData.SetupAction_SetupSuccessfulRebootRequired
                    }

                    $warningParameters = @{
                        ErrorAction     = 'Stop'
                        WarningAction   = 'SilentlyContinue'
                        WarningVariable = 'setupWarnings'
                    }

                    $result = @(Install-SqlDscServer @defaultSetupParameters @warningParameters)

                    $setupWarnings.Count | Should-Be 1
                    $setupWarnings[0].Message | Should-Be $expectedWarning
                    $result.Count | Should-Be 0
                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
                }
            }
        }
    }

    Context 'When using a ''ConfigurationFile''' {
        BeforeAll {
            Mock -CommandName Assert-SetupActionProperties
            Mock -CommandName Assert-ElevatedUser

            Mock -CommandName Test-Path -ParameterFilter {
                $Path -match 'MyConfig\.ini'
            } -MockWith {
                return $true
            }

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
                    ConfigurationFile = 'C:\MyConfig.ini'
                    MediaPath         = '\SqlMedia'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        # cspell: disable-next
                        $ArgumentList | Should-MatchString -CaseSensitive '\/CONFIGURATIONFILE="C:\\MyConfig\.ini"'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        # cspell: disable-next
                        $ArgumentList | Should-MatchString -CaseSensitive '\/CONFIGURATIONFILE="C:\\MyConfig\.ini"'

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName  = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx  = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    ConfigurationFile = 'C:\MyConfig.ini'
                    MediaPath         = '\SqlMedia'
                    Force             = $true
                    ErrorAction       = 'Stop'
                }
            }

            BeforeEach {
                $installSqlDscServerParameters = $mockDefaultParameters.Clone()
            }

            It 'Should call the mock with the correct argument string' {
                $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                Install-SqlDscServer @installSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When setup action is ''Install'' for installing Azure Arc Agent (parameter set InstallAzureArcAgent)' {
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
                    Install                     = $true
                    AcceptLicensingTerms        = $true
                    MediaPath                   = '\SqlMedia'
                    AzureSubscriptionId         = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                    AzureResourceGroup          = 'MyResourceGroup'
                    AzureRegion                 = 'West-US'
                    AzureTenantId               = '7e52fb9e-6aad-426c-98c4-7d2f11f7e94b'
                    AzureServicePrincipal       = 'MyServicePrincipal'
                    AzureServicePrincipalSecret = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    ErrorAction                 = 'Stop'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZUREREGION="West-US"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURETENANTID="7e52fb9e-6aad-426c-98c4-7d2f11f7e94b"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=AZUREEXTENSION' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZUREREGION="West-US"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURETENANTID="7e52fb9e-6aad-426c-98c4-7d2f11f7e94b"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=AZUREEXTENSION' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Install-SqlDscServer -WhatIf @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName  = 'AzureArcProxy'
                MockParameterValue = 'proxy.company.local'
                MockExpectedRegEx  = '\/AZUREARCPROXY="proxy\.company\.local"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                $mockDefaultParameters = @{
                    Install                     = $true
                    AcceptLicensingTerms        = $true
                    MediaPath                   = '\SqlMedia'
                    AzureSubscriptionId         = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                    AzureResourceGroup          = 'MyResourceGroup'
                    AzureRegion                 = 'West-US'
                    AzureTenantId               = '7e52fb9e-6aad-426c-98c4-7d2f11f7e94b'
                    AzureServicePrincipal       = 'MyServicePrincipal'
                    AzureServicePrincipalSecret = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    Force                       = $true
                    ErrorAction                 = 'Stop'
                }
            }

            BeforeEach {
                $installSqlDscServerParameters = $mockDefaultParameters.Clone()
            }

            It 'Should call the mock with the correct argument string' {
                $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                Install-SqlDscServer @installSqlDscServerParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When parameter set is ''InstallRole''' {
        BeforeAll {
            Mock -CommandName Assert-SetupActionProperties
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Test-Path -ParameterFilter {
                $Path -match 'setup\.exe'
            } -MockWith {
                return $true
            }
        }

        Context 'When role is ''SPI_AS_NewFarm''' {
            Context 'When specifying only mandatory parameters' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    $mockDefaultParameters = @{
                        Install              = $true
                        AcceptLicensingTerms = $true
                        MediaPath            = '\SqlMedia'
                        Role                 = 'SPI_AS_NewFarm'
                        ErrorAction          = 'Stop'
                    }
                }

                Context 'When using parameter Confirm with value $false' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=SPI_AS_NEWFARM' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=SPI_AS_NEWFARM' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }

                Context 'When using parameter WhatIf' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
                @{
                    MockParameterName  = 'FarmAccount'
                    MockParameterValue = 'DOMAIN\User'
                    MockExpectedRegEx  = '\/FARMACCOUNT="DOMAIN\\User"' # cspell: disable-line
                }
                @{
                    MockParameterName  = 'FarmPassword'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx  = '\/FARMPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                }
                @{
                    MockParameterName  = 'Passphrase'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx  = '\/PASSPHRASE="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                }
                @{
                    MockParameterName  = 'FarmAdminiPort' # cspell: disable-line
                    MockParameterValue = '18000'
                    MockExpectedRegEx  = '\/FARMADMINIPORT=18000' # cspell: disable-line
                }
            ) {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    $mockDefaultParameters = @{
                        Install              = $true
                        AcceptLicensingTerms = $true
                        MediaPath            = '\SqlMedia'
                        Role                 = 'SPI_AS_NewFarm'
                        Force                = $true
                        ErrorAction          = 'Stop'
                    }
                }

                BeforeEach {
                    $installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }

                It 'Should call the mock with the correct argument string' {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    Install-SqlDscServer @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When role is ''AllFeatures_WithDefaults''' {
            Context 'When specifying only mandatory parameters' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    $mockDefaultParameters = @{
                        Install              = $true
                        AcceptLicensingTerms = $true
                        MediaPath            = '\SqlMedia'
                        Role                 = 'AllFeatures_WithDefaults'
                        ErrorAction          = 'Stop'
                    }
                }

                Context 'When using parameter Confirm with value $false' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=ALLFEATURES_WITHDEFAULTS' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=ALLFEATURES_WITHDEFAULTS' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }

                Context 'When using parameter WhatIf' {
                    It 'Should call the mock with the correct argument string' {
                        Install-SqlDscServer -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
                @{
                    MockParameterName  = 'Features' # cspell: disable-line
                    MockParameterValue = 'SqlEngine', 'RS'
                    MockExpectedRegEx  = '\/FEATURES=SQLENGINE,RS' # cspell: disable-line
                }
                @{
                    MockParameterName  = 'AddCurrentUserAsSqlAdmin' # cspell: disable-line
                    MockParameterValue = $true
                    MockExpectedRegEx  = '\/ADDCURRENTUSERASSQLADMIN=True' # cspell: disable-line
                }
            ) {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    $mockDefaultParameters = @{
                        Install              = $true
                        AcceptLicensingTerms = $true
                        MediaPath            = '\SqlMedia'
                        Role                 = 'AllFeatures_WithDefaults'
                        Force                = $true
                        ErrorAction          = 'Stop'
                    }
                }

                BeforeEach {
                    $installSqlDscServerParameters = $mockDefaultParameters.Clone()
                }

                It 'Should call the mock with the correct argument string' {
                    $installSqlDscServerParameters.$MockParameterName = $MockParameterValue

                    Install-SqlDscServer @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }
}
