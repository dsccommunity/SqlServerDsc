[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Invoke-SetupAction' -Tag 'Private' {
    It 'Should have exactly sixteen parameter sets' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            (Get-Command -Name 'Invoke-SetupAction').ParameterSets.Count | Should-Be 16
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <ushort>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint>] [-SqlMaxMemory <uint>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallRole'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -Role <string> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-InstanceName <string>] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-Features <string[]>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-FarmAccount <string>] [-FarmPassword <securestring>] [-Passphrase <securestring>] [-FarmAdminiPort <ushort>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-AddCurrentUserAsSqlAdmin] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <ushort>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint>] [-SqlMaxMemory <uint>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallAzureArcAgent'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -AzureSubscriptionId <string> -AzureResourceGroup <string> -AzureRegion <string> -AzureTenantId <string> -AzureServicePrincipal <string> -AzureServicePrincipalSecret <securestring> [-AzureArcProxy <string>] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'UsingConfigurationFile'
            # cSpell: disable-next
            MockExpectedParameters = '-ConfigurationFile <string> -MediaPath <string> [-AgtSvcPassword <securestring>] [-ASSvcPassword <securestring>] [-SqlSvcPassword <securestring>] [-ISSvcPassword <securestring>] [-RSSvcPassword <securestring>] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Uninstall'
            # cSpell: disable-next
            MockExpectedParameters = '-Uninstall -MediaPath <string> -InstanceName <string> -Features <string[]> [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'PrepareImage'
            # cSpell: disable-next
            MockExpectedParameters = '-PrepareImage -AcceptLicensingTerms -MediaPath <string> -Features <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'CompleteImage'
            # cSpell: disable-next
            MockExpectedParameters = '-CompleteImage -AcceptLicensingTerms -MediaPath <string> [-InstanceName <string>] [-Enu] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Upgrade'
            # cSpell: disable-next
            MockExpectedParameters = '-Upgrade -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstanceDir <string>] [-InstanceId <string>] [-ProductKey <string>] [-BrowserSvcStartupType <string>] [-FTUpgradeOption <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-AllowUpgradeForSSRSSharePointMode] [-AllowDqRemoval] [-FailoverClusterRollOwnership <ushort>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'EditionUpgrade'
            # cSpell: disable-next
            MockExpectedParameters = '-EditionUpgrade -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -ProductKey <string> [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Repair'
            # cSpell: disable-next
            MockExpectedParameters = '-Repair -MediaPath <string> -InstanceName <string> [-Enu] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'RebuildDatabase'
            # cSpell: disable-next
            MockExpectedParameters = '-RebuildDatabase -MediaPath <string> -InstanceName <string> -SqlSysAdminAccounts <string[]> [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-InstallFailoverCluster -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> -InstallSqlDataDir <string> -SqlSysAdminAccounts <string[]> -FailoverClusterNetworkName <string> -FailoverClusterIPAddresses <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-FailoverClusterGroup <string>] [-FailoverClusterDisks <string[]>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'PrepareFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-PrepareFailoverCluster -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-FileStreamLevel <ushort>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'CompleteFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-CompleteFailoverCluster -MediaPath <string> -InstanceName <string> -InstallSqlDataDir <string> -SqlSysAdminAccounts <string[]> -FailoverClusterNetworkName <string> -FailoverClusterIPAddresses <string[]> [-Enu] [-ProductKey <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <ushort>] [-SqlTempDbFileSize <ushort>] [-SqlTempDbFileGrowth <ushort>] [-SqlTempDbLogFileSize <ushort>] [-SqlTempDbLogFileGrowth <ushort>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-RsInstallMode <string>] [-FailoverClusterGroup <string>] [-FailoverClusterDisks <string[]>] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'AddNode'
            # cSpell: disable-next
            MockExpectedParameters = '-AddNode -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -FailoverClusterIPAddresses <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <ushort>] [-PBEndPortRange <ushort>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'RemoveNode'
            # cSpell: disable-next
            MockExpectedParameters = '-RemoveNode -MediaPath <string> -InstanceName <string> [-ConfirmIPDependencyChange] [-Timeout <uint>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Install'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <uint16>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint32>] [-SqlMaxMemory <uint32>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallRole'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -Role <string> [-SuppressPrivacyStatementNotice] [-IAcknowledgeEntCalLimits] [-InstanceName <string>] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-Features <string[]>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBDMSSvcAccount <string>] [-PBDMSSvcPassword <securestring>] [-PBDMSSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-FarmAccount <string>] [-FarmPassword <securestring>] [-Passphrase <securestring>] [-FarmAdminiPort <uint16>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-AddCurrentUserAsSqlAdmin] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlSvcInstantFileInit] [-SqlUserDbLogDir <string>] [-SqlMaxDop <uint16>] [-UseSqlRecommendedMemoryLimits] [-SqlMinMemory <uint32>] [-SqlMaxMemory <uint32>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-MPYCacheDirectory <string>] [-MRCacheDirectory <string>] [-SqlInstJava] [-SqlJavaDir <string>] [-AzureSubscriptionId <string>] [-AzureResourceGroup <string>] [-AzureRegion <string>] [-AzureTenantId <string>] [-AzureServicePrincipal <string>] [-AzureServicePrincipalSecret <securestring>] [-AzureArcProxy <string>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallAzureArcAgent'
            # cSpell: disable-next
            MockExpectedParameters = '-Install -AcceptLicensingTerms -MediaPath <string> -AzureSubscriptionId <string> -AzureResourceGroup <string> -AzureRegion <string> -AzureTenantId <string> -AzureServicePrincipal <string> -AzureServicePrincipalSecret <securestring> [-AzureArcProxy <string>] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'UsingConfigurationFile'
            # cSpell: disable-next
            MockExpectedParameters = '-ConfigurationFile <string> -MediaPath <string> [-AgtSvcPassword <securestring>] [-ASSvcPassword <securestring>] [-SqlSvcPassword <securestring>] [-ISSvcPassword <securestring>] [-RSSvcPassword <securestring>] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Uninstall'
            # cSpell: disable-next
            MockExpectedParameters = '-Uninstall -MediaPath <string> -InstanceName <string> -Features <string[]> [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'PrepareImage'
            # cSpell: disable-next
            MockExpectedParameters = '-PrepareImage -AcceptLicensingTerms -MediaPath <string> -Features <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'CompleteImage'
            # cSpell: disable-next
            MockExpectedParameters = '-CompleteImage -AcceptLicensingTerms -MediaPath <string> [-InstanceName <string>] [-Enu] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-AgtSvcStartupType <string>] [-BrowserSvcStartupType <string>] [-EnableRanU] [-InstallSqlDataDir <string>] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlSysAdminAccounts <string[]>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-NpEnabled] [-TcpEnabled] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Upgrade'
            # cSpell: disable-next
            MockExpectedParameters = '-Upgrade -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstanceDir <string>] [-InstanceId <string>] [-ProductKey <string>] [-BrowserSvcStartupType <string>] [-FTUpgradeOption <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-AllowUpgradeForSSRSSharePointMode] [-AllowDqRemoval] [-FailoverClusterRollOwnership <uint16>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'EditionUpgrade'
            # cSpell: disable-next
            MockExpectedParameters = '-EditionUpgrade -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -ProductKey <string> [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'Repair'
            # cSpell: disable-next
            MockExpectedParameters = '-Repair -MediaPath <string> -InstanceName <string> [-Enu] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'RebuildDatabase'
            # cSpell: disable-next
            MockExpectedParameters = '-RebuildDatabase -MediaPath <string> -InstanceName <string> -SqlSysAdminAccounts <string[]> [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'InstallFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-InstallFailoverCluster -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> -InstallSqlDataDir <string> -SqlSysAdminAccounts <string[]> -FailoverClusterNetworkName <string> -FailoverClusterIPAddresses <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-ASSvcStartupType <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-SqlSvcStartupType <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-FailoverClusterGroup <string>] [-FailoverClusterDisks <string[]>] [-SkipRules <string[]>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'PrepareFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-PrepareFailoverCluster -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -Features <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-InstallSharedDir <string>] [-InstallSharedWowDir <string>] [-InstanceDir <string>] [-InstanceId <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-FileStreamLevel <uint16>] [-FileStreamShareName <string>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-ISSvcStartupType <string>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-RSSvcStartupType <string>] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'CompleteFailoverCluster'
            # cSpell: disable-next
            MockExpectedParameters = '-CompleteFailoverCluster -MediaPath <string> -InstanceName <string> -InstallSqlDataDir <string> -SqlSysAdminAccounts <string[]> -FailoverClusterNetworkName <string> -FailoverClusterIPAddresses <string[]> [-Enu] [-ProductKey <string>] [-ASBackupDir <string>] [-ASCollation <string>] [-ASConfigDir <string>] [-ASDataDir <string>] [-ASLogDir <string>] [-ASTempDir <string>] [-ASServerMode <string>] [-ASSysAdminAccounts <string[]>] [-ASProviderMSOLAP] [-SqlBackupDir <string>] [-SecurityMode <string>] [-SAPwd <securestring>] [-SqlCollation <string>] [-SqlTempDbDir <string>] [-SqlTempDbLogDir <string>] [-SqlTempDbFileCount <uint16>] [-SqlTempDbFileSize <uint16>] [-SqlTempDbFileGrowth <uint16>] [-SqlTempDbLogFileSize <uint16>] [-SqlTempDbLogFileGrowth <uint16>] [-SqlUserDbDir <string>] [-SqlUserDbLogDir <string>] [-RsInstallMode <string>] [-FailoverClusterGroup <string>] [-FailoverClusterDisks <string[]>] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'AddNode'
            # cSpell: disable-next
            MockExpectedParameters = '-AddNode -AcceptLicensingTerms -MediaPath <string> -InstanceName <string> -FailoverClusterIPAddresses <string[]> [-IAcknowledgeEntCalLimits] [-Enu] [-UpdateEnabled] [-UpdateSource <string>] [-PBEngSvcAccount <string>] [-PBEngSvcPassword <securestring>] [-PBEngSvcStartupType <string>] [-PBStartPortRange <uint16>] [-PBEndPortRange <uint16>] [-PBScaleOut] [-ProductKey <string>] [-AgtSvcAccount <string>] [-AgtSvcPassword <securestring>] [-ASSvcAccount <string>] [-ASSvcPassword <securestring>] [-SqlSvcAccount <string>] [-SqlSvcPassword <securestring>] [-ISSvcAccount <string>] [-ISSvcPassword <securestring>] [-RsInstallMode <string>] [-RSSvcAccount <string>] [-RSSvcPassword <securestring>] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SetupAction'
            MockParameterSetName   = 'RemoveNode'
            # cSpell: disable-next
            MockExpectedParameters = '-RemoveNode -MediaPath <string> -InstanceName <string> [-ConfirmIPDependencyChange] [-Timeout <uint32>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

            $mockCmdletBinding = (Get-Command -Name 'Invoke-SetupAction').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Invoke-SetupAction'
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
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'Role'
            MockExpectedValues = @('ALLFeatures_WithDefaults', 'SPI_AS_NewFarm', 'SPI_AS_ExistingFarm')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'PBEngSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'PBDMSSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'AgtSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'ASServerMode'
            MockExpectedValues = @('Multidimensional', 'PowerPivot', 'Tabular')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'ASSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'BrowserSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'FTUpgradeOption'
            MockExpectedValues = @('Rebuild', 'Reset', 'Import')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'SecurityMode'
            MockExpectedValues = @('SQL')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'SqlSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'ISSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
        @{
            MockCommandName    = 'Invoke-SetupAction'
            MockParameterName  = 'RSSvcStartupType'
            MockExpectedValues = @('Automatic', 'Disabled', 'Manual')
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'FarmAdminiPort'
            MockMinimum       = 0
            MockMaximum       = 65536
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlTempDbFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlTempDbFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlTempDbLogFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlTempDbLogFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlMaxDop'
            MockMinimum       = 0
            MockMaximum       = 32767
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlMinMemory'
            MockMinimum       = 0
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'SqlMaxMemory'
            MockMinimum       = 0
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'FileStreamLevel'
            MockMinimum       = 0
            MockMaximum       = 3
        }
        @{
            MockCommandName   = 'Invoke-SetupAction'
            MockParameterName = 'FailoverClusterRollOwnership'
            MockMinimum       = 0
            MockMaximum       = 2
        }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Set-StrictMode -Version 1.0

            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }
    }

    Context 'When passing no existent path to parameter MediaPath' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser

            InModuleScope -ScriptBlock {
                $script:mockDefaultParameters = @{
                    Install = $true
                    AcceptLicensingTerms = $true
                    MediaPath = $TestDrive # Updated to an invalid path to test error handling
                    Force = $true
                }
            }
        }

        It 'Should throw an error when the MediaPath does not exist' {
            InModuleScope -ScriptBlock {
                $null = { Invoke-SetupAction @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage "Cannot validate argument on parameter 'MediaPath'. The specified media path does not exist or does not contain 'setup.exe'."
            }
        }
    }

    Context 'When passing no existent path to parameter ConfigurationFile' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser

            InModuleScope -ScriptBlock {
                $script:mockDefaultParameters = @{
                    Install = $true
                    AcceptLicensingTerms = $true
                    # Invalid path to test error handling
                    ConfigurationFile = "$TestDrive/config.ini"
                    Force = $true
                }
            }
        }

        It 'Should throw when ConfigurationFile does not exist' {
            InModuleScope -ScriptBlock {
                $null = { Invoke-SetupAction @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage "Cannot validate argument on parameter 'ConfigurationFile'. The specified configuration file was not found."
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine', 'AZUREEXTENSION'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                    }
                }
            }

            Context 'When DSC enables diagnostic streams' {
                BeforeAll {
                    $mockPreviousTraceLevel = $env:DSC_TRACE_LEVEL
                    $env:DSC_TRACE_LEVEL = 'trace'
                }

                AfterAll {
                    $env:DSC_TRACE_LEVEL = $mockPreviousTraceLevel
                }

                It 'Should keep setup quiet without explicit command options' {
                    InModuleScope -ScriptBlock {
                        $VerbosePreference = 'Continue'
                        $DebugPreference = 'Continue'

                        Set-StrictMode -Version 1.0
                        Invoke-SetupAction @mockDefaultParameters -Confirm:$false 4>$null 5>$null
                    }

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It -ParameterFilter {
                        $ArgumentList -match '^/QUIET ' -and $ArgumentList -notmatch '/INDICATEPROGRESS'
                    }
                }

                It 'Should honor explicit verbose and debug options' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        Invoke-SetupAction @mockDefaultParameters -Confirm:$false -Verbose -Debug 4>$null 5>$null
                    }

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It -ParameterFilter {
                        $ArgumentList -match '^/QUIETSIMPLE ' -and $ArgumentList -match '/INDICATEPROGRESS'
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
                        $null = { Invoke-SetupAction -Confirm:$false @mockDefaultParameters } |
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
                        $null = { Invoke-SetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -FullyQualifiedErrorId 'ISA0001,Invoke-SetupAction'
                    }
                }
            }

            Context 'When Assert-ElevatedUser fails' {
                BeforeAll {
                    Mock -CommandName Assert-ElevatedUser -MockWith {
                        throw 'Invalid setup environment'
                    }
                }

                It 'Should stop before launching setup' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { Invoke-SetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Invalid setup environment'
                    }

                    Should-NotInvoke -CommandName Start-SqlSetupProcess
                }
            }

            Context 'When Assert-SetupActionProperties fails' {
                BeforeAll {
                    Mock -CommandName Assert-SetupActionProperties -MockWith {
                        throw 'Invalid setup environment'
                    }
                }

                It 'Should stop before launching setup' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { Invoke-SetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Invalid setup environment'
                    }

                    Should-NotInvoke -CommandName Start-SqlSetupProcess
                }
            }

            Context 'When Test-IsNumericType fails' {
                BeforeAll {
                    Mock -CommandName Test-IsNumericType -MockWith {
                        throw 'Invalid setup environment'
                    }
                }

                It 'Should stop before launching setup' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { Invoke-SetupAction -Confirm:$false @mockDefaultParameters } |
                            Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Invalid setup environment'
                    }

                    Should-NotInvoke -CommandName Start-SqlSetupProcess
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE,AZUREEXTENSION'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE,AZUREEXTENSION'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User'
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'SuppressPrivacyStatementNotice'
                MockParameterValue = $true
                MockExpectedRegEx = '\/SUPPRESSPRIVACYSTATEMENTNOTICE\s*' # cspell: disable-line
            }
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedDir'
                # This value intentionally ends with a backslash to test so that it is removed.
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\'
                MockExpectedRegEx = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedWOWDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceDir'
                <#
                    This value intentionally has 'D:\' to validate that the backslash
                    is not removed and that the argument is passed without double-quotes.
                #>
                MockParameterValue = 'D:\'
                MockExpectedRegEx = '\/INSTANCEDIR=D:\\' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBDMSSvcAccount' # cspell: disable-line
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBDMSSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBDMSSvcPassword' # cspell: disable-line
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBDMSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBDMSSvcStartupType' # cspell: disable-line
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBDMSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/AGTSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASBackupDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Backup'
                MockExpectedRegEx = '\/ASBACKUPDIR="C:\\MSOLAP13\.INST2016\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASConfigDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Config'
                MockExpectedRegEx = '\/ASCONFIGDIR="C:\\MSOLAP13\.INST2016\\Config"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASDataDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Data'
                MockExpectedRegEx = '\/ASDATADIR="C:\\MSOLAP13\.INST2016\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASLogDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Log'
                MockExpectedRegEx = '\/ASLOGDIR="C:\\MSOLAP13\.INST2016\\Log"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASTempDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Temp'
                MockExpectedRegEx = '\/ASTEMPDIR="C:\\MSOLAP13\.INST2016\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASCollation'
                MockParameterValue = 'latin1_general_100'
                MockExpectedRegEx = '\/ASCOLLATION="latin1_general_100"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASServerMode'
                MockParameterValue = 'Multidimensional'
                MockExpectedRegEx = '\/ASSERVERMODE=MULTIDIMENSIONAL' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ASSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ASSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASSysAdminAccounts'
                MockParameterValue = 'COMPANY\SQL Administrators', 'LocalUser'
                MockExpectedRegEx = '\/ASSYSADMINACCOUNTS="COMPANY\\SQL Administrators" "LocalUser"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASProviderMSOLAP'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ASPROVIDERMSOLAP=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'BrowserSvcStartupType'
                MockParameterValue = 'Manual'
                MockExpectedRegEx = '\/BROWSERSVCSTARTUPTYPE="Manual"' # cspell: disable-line
            }
            @{
                MockParameterName = 'EnableRanU'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENABLERANU' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSqlDataDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlBackupDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Backup'
                MockExpectedRegEx = '\/SQLBACKUPDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SecurityMode'
                MockParameterValue = 'SQL'
                MockExpectedRegEx = '\/SECURITYMODE="SQL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/SQLSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcInstantFileInit'
                MockParameterValue = $true
                MockExpectedRegEx = '\/SQLSVCINSTANTFILEINIT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlMaxDop'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLMAXDOP=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'UseSqlRecommendedMemoryLimits'
                MockParameterValue = $true
                MockExpectedRegEx = '\/USESQLRECOMMENDEDMEMORYLIMITS' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlMinMemory'
                MockParameterValue = 1000
                MockExpectedRegEx = '\/SQLMINMEMORY=1000' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlMaxMemory'
                MockParameterValue = 2147483647
                MockExpectedRegEx = '\/SQLMAXMEMORY=2147483647' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamShareName'
                MockParameterValue = 'ShareName'
                MockExpectedRegEx = '\/FILESTREAMSHARENAME="ShareName"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'NpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/NPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'TcpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/TCPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/RSSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/RSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                # Argument is reserved for future use, see SQL Server documentation.
                MockParameterName = 'MPYCacheDirectory'
                MockParameterValue = 'C:\Temp'
                MockExpectedRegEx = '\/MPYCACHEDIRECTORY="C:\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName = 'MRCacheDirectory'
                MockParameterValue = 'C:\Temp'
                MockExpectedRegEx = '\/MRCACHEDIRECTORY="C:\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlInstJava'
                MockParameterValue = $true
                MockExpectedRegEx = '\/SQL_INST_JAVA' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlJavaDir'
                MockParameterValue = 'C:\Java'
                MockExpectedRegEx = '\/SQLJAVADIR="C:\\Java"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureSubscriptionId'
                MockParameterValue = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                MockExpectedRegEx = '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureResourceGroup'
                MockParameterValue = 'MyResourceGroup'
                MockExpectedRegEx = '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureRegion'
                MockParameterValue = 'West-US'
                MockExpectedRegEx = '\/AZUREREGION="West-US"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureTenantId'
                MockParameterValue = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                MockExpectedRegEx = '\/AZURETENANTID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureServicePrincipal'
                MockParameterValue = 'MyServicePrincipal'
                MockExpectedRegEx = '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureServicePrincipalSecret'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureArcProxy'
                MockParameterValue = 'proxy.company.local'
                MockExpectedRegEx = '\/AZUREARCPROXY="proxy\.company\.local"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SkipRules'
                MockParameterValue = 'Cluster_VerifyForErrors'
                MockExpectedRegEx = '\/SKIPRULES="Cluster_VerifyForErrors"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying sensitive parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBDMSSvcPassword' # cspell: disable-line
                MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                MockExpectedRegEx = '\/PBDMSSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey' # cspell: disable-line
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword' # cspell: disable-line
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="\*{8}"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AzureServicePrincipalSecret'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AZURESERVICEPRINCIPALSECRET="\*{8}"' # cspell: disable-line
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
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User'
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
                    $null = Invoke-SetupAction @installSqlDscServerParameters -Verbose 4> $null

                    $mockVerboseMessage = $script:localizedData.Invoke_SetupAction_SetupArguments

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
                    } -Scope It -Times 1
                }
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Upgrade = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Upgrade'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Upgrade'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTANCEDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'BrowserSvcStartupType'
                MockParameterValue = 'Manual'
                MockExpectedRegEx = '\/BROWSERSVCSTARTUPTYPE="Manual"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FTUpgradeOption'
                MockParameterValue = 'Reset'
                MockExpectedRegEx = '\/FTUPGRADEOPTION="Reset"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AllowUpgradeForSSRSSharePointMode'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ALLOWUPGRADEFORSSRSSHAREPOINTMODE=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'AllowDqRemoval'
                MockParameterValue = $true
                MockExpectedRegEx = '\/IACCEPTDQUNINSTALL\s*' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterRollOwnership'
                MockParameterValue = 2
                MockExpectedRegEx = '\/FAILOVERCLUSTERROLLOWNERSHIP=2' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Upgrade = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        InstallFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                        InstallSqlDataDir = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                        FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=InstallFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=InstallFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        InstallFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                        InstallSqlDataDir = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                        FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
                        FailoverClusterIPAddresses = '192.168.0.46'
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedWOWDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTANCEDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASBackupDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Backup'
                MockExpectedRegEx = '\/ASBACKUPDIR="C:\\MSOLAP13\.INST2016\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASConfigDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Config'
                MockExpectedRegEx = '\/ASCONFIGDIR="C:\\MSOLAP13\.INST2016\\Config"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASDataDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Data'
                MockExpectedRegEx = '\/ASDATADIR="C:\\MSOLAP13\.INST2016\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASLogDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Log'
                MockExpectedRegEx = '\/ASLOGDIR="C:\\MSOLAP13\.INST2016\\Log"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASTempDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Temp'
                MockExpectedRegEx = '\/ASTEMPDIR="C:\\MSOLAP13\.INST2016\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASCollation'
                MockParameterValue = 'latin1_general_100'
                MockExpectedRegEx = '\/ASCOLLATION="latin1_general_100"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASServerMode'
                MockParameterValue = 'Multidimensional'
                MockExpectedRegEx = '\/ASSERVERMODE=MULTIDIMENSIONAL' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ASSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ASSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASSysAdminAccounts'
                MockParameterValue = 'COMPANY\SQL Administrators', 'LocalUser'
                MockExpectedRegEx = '\/ASSYSADMINACCOUNTS="COMPANY\\SQL Administrators" "LocalUser"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASProviderMSOLAP'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ASPROVIDERMSOLAP=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlBackupDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Backup'
                MockExpectedRegEx = '\/SQLBACKUPDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SecurityMode'
                MockParameterValue = 'SQL'
                MockExpectedRegEx = '\/SECURITYMODE="SQL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/SQLSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamShareName'
                MockParameterValue = 'ShareName'
                MockExpectedRegEx = '\/FILESTREAMSHARENAME="ShareName"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/RSSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/RSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SkipRules'
                MockParameterValue = 'Cluster_VerifyForErrors'
                MockExpectedRegEx = '\/SKIPRULES="Cluster_VerifyForErrors"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterGroup'
                MockParameterValue = 'TESTCLU01A' # cspell: disable-line
                MockExpectedRegEx = '\/FAILOVERCLUSTERGROUP="TESTCLU01A"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterDisks'
                # This is the failover cluster resource name.
                MockParameterValue = @(
                    'SysData'
                )
                MockExpectedRegEx = '\/FAILOVERCLUSTERDISKS="SysData"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterDisks'
                # This is the failover cluster resource names.
                MockParameterValue = @(
                    'Backup'
                    'SysData'
                    'TempDbData'
                    'TempDbLogs'
                    'UserData'
                    'UserLogs'
                )
                MockExpectedRegEx = '\/FAILOVERCLUSTERDISKS="Backup;SysData;TempDbData;TempDbLogs;UserData;UserLogs"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        InstallFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                        InstallSqlDataDir = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                        FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
                        FailoverClusterIPAddresses = '192.168.0.46'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        PrepareFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        PrepareFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedWOWDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTANCEDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ASSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamShareName'
                MockParameterValue = 'ShareName'
                MockExpectedRegEx = '\/FILESTREAMSHARENAME="ShareName"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/ISSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/RSSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/RSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        PrepareFailoverCluster = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case in the value.
                        Features = 'SqlEngine'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''CompleteFailoverCluster''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        CompleteFailoverCluster = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                        InstallSqlDataDir = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                        FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteFailoverCluster'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'ASBackupDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Backup'
                MockExpectedRegEx = '\/ASBACKUPDIR="C:\\MSOLAP13\.INST2016\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASConfigDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Config'
                MockExpectedRegEx = '\/ASCONFIGDIR="C:\\MSOLAP13\.INST2016\\Config"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASDataDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Data'
                MockExpectedRegEx = '\/ASDATADIR="C:\\MSOLAP13\.INST2016\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASLogDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Log'
                MockExpectedRegEx = '\/ASLOGDIR="C:\\MSOLAP13\.INST2016\\Log"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASTempDir'
                MockParameterValue = 'C:\MSOLAP13.INST2016\Temp'
                MockExpectedRegEx = '\/ASTEMPDIR="C:\\MSOLAP13\.INST2016\\Temp"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASCollation'
                MockParameterValue = 'latin1_general_100'
                MockExpectedRegEx = '\/ASCOLLATION="latin1_general_100"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASServerMode'
                MockParameterValue = 'Multidimensional'
                MockExpectedRegEx = '\/ASSERVERMODE=MULTIDIMENSIONAL' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASSysAdminAccounts'
                MockParameterValue = 'COMPANY\SQL Administrators', 'LocalUser'
                MockExpectedRegEx = '\/ASSYSADMINACCOUNTS="COMPANY\\SQL Administrators" "LocalUser"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ASProviderMSOLAP'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ASPROVIDERMSOLAP=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSqlDataDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlBackupDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Backup'
                MockExpectedRegEx = '\/SQLBACKUPDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SecurityMode'
                MockParameterValue = 'SQL'
                MockExpectedRegEx = '\/SECURITYMODE="SQL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterGroup'
                MockParameterValue = 'TESTCLU01A' # cspell: disable-line
                MockExpectedRegEx = '\/FAILOVERCLUSTERGROUP="TESTCLU01A"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterDisks'
                # This is the failover cluster resource name.
                MockParameterValue = @(
                    'SysData'
                )
                MockExpectedRegEx = '\/FAILOVERCLUSTERDISKS="SysData"' # cspell: disable-line
            }
            @{
                MockParameterName = 'FailoverClusterDisks'
                # This is the failover cluster resource names.
                MockParameterValue = @(
                    'Backup'
                    'SysData'
                    'TempDbData'
                    'TempDbLogs'
                    'UserData'
                    'UserLogs'
                )
                MockExpectedRegEx = '\/FAILOVERCLUSTERDISKS="Backup;SysData;TempDbData;TempDbLogs;UserData;UserLogs"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ConfirmIPDependencyChange'
                MockParameterValue = $true
                MockExpectedRegEx = '\/CONFIRMIPDEPENDENCYCHANGE=1' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        CompleteFailoverCluster = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                        InstallSqlDataDir = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                        FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        AddNode = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=AddNode'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=AddNode'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        AddNode = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ASSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/ISSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ConfirmIPDependencyChange'
                MockParameterValue = $true
                MockExpectedRegEx = '\/CONFIRMIPDEPENDENCYCHANGE=1' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        AddNode = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        FailoverClusterIPAddresses = @(
                            'IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255',
                            'IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2' # cspell: disable-line
                            'IPv6;DHCP;ClusterNetwork3'
                            'IPv4;DHCP;ClusterNetwork4'
                        )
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''RemoveNode''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        RemoveNode = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=RemoveNode'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=RemoveNode'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'ConfirmIPDependencyChange'
                MockParameterValue = $true
                MockExpectedRegEx = '\/CONFIRMIPDEPENDENCYCHANGE=1' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        RemoveNode = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        ConfigurationFile = 'C:\MyConfig.ini'
                        MediaPath = '\SqlMedia'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            # cspell: disable-next
                            $ArgumentList | Should-MatchString -CaseSensitive '\/CONFIGURATIONFILE="C:\\MyConfig\.ini"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            # cspell: disable-next
                            $ArgumentList | Should-MatchString -CaseSensitive '\/CONFIGURATIONFILE="C:\\MyConfig\.ini"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AsSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ASSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'ISSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/ISSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        ConfigurationFile = 'C:\MyConfig.ini'
                        MediaPath = '\SqlMedia'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''RebuildDatabase''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        RebuildDatabase = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        SqlSysAdminAccounts = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=RebuildDatabase'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=RebuildDatabase'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        RebuildDatabase = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        SqlSysAdminAccounts = 'DOMAIN\User'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''EditionUpgrade''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        EditionUpgrade = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        ProductKey = '22222-00000-00000-00000-00000'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=EditionUpgrade'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/PID="22222-00000-00000-00000-00000"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=EditionUpgrade'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/PID="22222-00000-00000-00000-00000"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'SkipRules'
                MockParameterValue = 'Cluster_VerifyForErrors'
                MockExpectedRegEx = '\/SKIPRULES="Cluster_VerifyForErrors"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        EditionUpgrade = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        ProductKey = '22222-00000-00000-00000-00000'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''Repair''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Repair = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Repair'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Repair'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        Repair = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Repair = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        PrepareImage = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine'
                        InstanceId = 'Instance'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareImage'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCEID="Instance"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=PrepareImage'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCEID="Instance"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'UpdateEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/UPDATEENABLED=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'UpdateSource'
                MockParameterValue = '\SqlMedia\Updates'
                MockExpectedRegEx = '\/UPDATESOURCE="\\SqlMedia\\Updates"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSharedWOWDir'
                MockParameterValue = 'C:\Program Files (x86)\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTALLSHAREDWOWDIR="C:\\Program Files \(x86\)\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server'
                MockExpectedRegEx = '\/INSTANCEDIR="C:\\Program Files\\Microsoft SQL Server"' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        PrepareImage = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine'
                        InstanceId = 'Instance'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''CompleteImage''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        CompleteImage = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceId = 'MSSQLSERVER'
                        SqlSvcAccount = 'NT Service\MSSQLSERVER'
                        AgtSvcAccount = 'NT Service\MSSQLSERVER'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteImage'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCEID="MSSQLSERVER"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteImage'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCEID="MSSQLSERVER"'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameters PBStartPortRange and PBEndPortRange' {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:installSqlDscServerParameters = @{
                        CompleteImage = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceId = 'MSSQLSERVER'
                        SqlSvcAccount = 'NT Service\MSSQLSERVER'
                        AgtSvcAccount = 'NT Service\MSSQLSERVER'
                        Force = $true
                        PBStartPortRange = 16450
                        PBEndPortRange = 16460
                    }
                }
            }

            It 'Should call the mock with the correct argument string' {
                InModuleScope -ScriptBlock {
                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive 'PBPORTRANGE=16450-16460' # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'InstanceName'
                MockParameterValue = 'INSTANCE'
                MockExpectedRegEx = '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'Enu'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENU\s*'
            }
            @{
                MockParameterName = 'InstanceId'
                MockParameterValue = 'Instance'
                MockExpectedRegEx = '\/INSTANCEID="Instance"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/PBENGSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/PBENGSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBEngSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/PBENGSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'PBScaleOut'
                MockParameterValue = $true
                MockExpectedRegEx = '\/PBSCALEOUT=True' # cspell: disable-line
            }
            @{
                MockParameterName = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx = '\/PID="22222-00000-00000-00000-00000"'
            }
            @{
                MockParameterName = 'AgtSvcAccount'
                MockParameterValue = 'NT Authority\NETWORK SERVICE'
                MockExpectedRegEx = '\/AGTSVCACCOUNT="NT Authority\\NETWORK SERVICE"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/AGTSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'AgtSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/AGTSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'BrowserSvcStartupType'
                MockParameterValue = 'Manual'
                MockExpectedRegEx = '\/BROWSERSVCSTARTUPTYPE="Manual"' # cspell: disable-line
            }
            @{
                MockParameterName = 'EnableRanU'
                MockParameterValue = $true
                MockExpectedRegEx = '\/ENABLERANU' # cspell: disable-line
            }
            @{
                MockParameterName = 'InstallSqlDataDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlBackupDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Backup'
                MockExpectedRegEx = '\/SQLBACKUPDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Backup"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLTEMPDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlUserDbLogDir'
                MockParameterValue = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                MockExpectedRegEx = '\/SQLUSERDBLOGDIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SecurityMode'
                MockParameterValue = 'SQL'
                MockExpectedRegEx = '\/SECURITYMODE="SQL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SAPwd'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SAPWD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlCollation'
                MockParameterValue = 'SQL_Latin1_General_CP1_CI_AS'
                MockExpectedRegEx = '\/SQLCOLLATION="SQL_Latin1_General_CP1_CI_AS"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/SQLSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/SQLSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/SQLSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileCount'
                MockParameterValue = 8
                MockExpectedRegEx = '\/SQLTEMPDBFILECOUNT=8' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileSize'
                MockParameterValue = 100
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILESIZE=100' # cspell: disable-line
            }
            @{
                MockParameterName = 'SqlTempDbLogFileGrowth'
                MockParameterValue = 10
                MockExpectedRegEx = '\/SQLTEMPDBLOGFILEGROWTH=10' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamLevel'
                MockParameterValue = 2
                MockExpectedRegEx = '\/FILESTREAMLEVEL=2' # cspell: disable-line
            }
            @{
                MockParameterName = 'FileStreamShareName'
                MockParameterValue = 'ShareName'
                MockExpectedRegEx = '\/FILESTREAMSHARENAME="ShareName"' # cspell: disable-line
            }
            @{
                MockParameterName = 'NpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/NPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'TcpEnabled'
                MockParameterValue = $true
                MockExpectedRegEx = '\/TCPENABLED=1' # cspell: disable-line
            }
            @{
                MockParameterName = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcAccount'
                MockParameterValue = 'DOMAIN\ServiceAccount$'
                MockExpectedRegEx = '\/RSSVCACCOUNT="DOMAIN\\ServiceAccount\$"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcPassword'
                MockParameterValue = 'jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force # cspell: disable-line
                MockExpectedRegEx = '\/RSSVCPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
            }
            @{
                MockParameterName = 'RSSvcStartupType'
                MockParameterValue = 'Automatic'
                MockExpectedRegEx = '\/RSSVCSTARTUPTYPE="Automatic"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        CompleteImage = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        InstanceId = 'MSSQLSERVER'
                        SqlSvcAccount = 'NT Service\MSSQLSERVER'
                        AgtSvcAccount = 'NT Service\MSSQLSERVER'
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
            }
        }
    }

    Context 'When setup action is ''Uninstall''' {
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Uninstall = $true
                        MediaPath = '\SqlMedia'
                        InstanceName = 'INSTANCE'
                        # Intentionally using both upper- and lower-case.
                        Features = 'SqlEngine'
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Uninstall'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Uninstall'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=SQLENGINE'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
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

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        AzureSubscriptionId = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                        AzureResourceGroup = 'MyResourceGroup'
                        AzureRegion = 'West-US'
                        AzureTenantId = '7e52fb9e-6aad-426c-98c4-7d2f11f7e94b'
                        AzureServicePrincipal = 'MyServicePrincipal'
                        AzureServicePrincipalSecret = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    }
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZUREREGION="West-US"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURETENANTID="7e52fb9e-6aad-426c-98c4-7d2f11f7e94b"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=AZUREEXTENSION'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -Force @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                            $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESUBSCRIPTIONID="5d19794a-89a4-4f0b-8d4e-58f213ea3546"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURERESOURCEGROUP="MyResourceGroup"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZUREREGION="West-US"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURETENANTID="7e52fb9e-6aad-426c-98c4-7d2f11f7e94b"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPAL="MyServicePrincipal"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/AZURESERVICEPRINCIPALSECRET="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                            $ArgumentList | Should-MatchString -CaseSensitive '\/FEATURES=AZUREEXTENSION'

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    InModuleScope -ScriptBlock {
                        $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                    }
                }
            }
        }

        Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
            @{
                MockParameterName = 'AzureArcProxy'
                MockParameterValue = 'proxy.company.local'
                MockExpectedRegEx = '\/AZUREARCPROXY="proxy\.company\.local"' # cspell: disable-line
            }
        ) {
            BeforeAll {
                Mock -CommandName Start-SqlSetupProcess -MockWith {
                    return 0
                } -RemoveParameterValidation 'FilePath'

                InModuleScope -ScriptBlock {
                    $script:mockDefaultParameters = @{
                        Install = $true
                        AcceptLicensingTerms = $true
                        MediaPath = '\SqlMedia'
                        AzureSubscriptionId = '5d19794a-89a4-4f0b-8d4e-58f213ea3546'
                        AzureResourceGroup = 'MyResourceGroup'
                        AzureRegion = 'West-US'
                        AzureTenantId = '7e52fb9e-6aad-426c-98c4-7d2f11f7e94b'
                        AzureServicePrincipal = 'MyServicePrincipal'
                        AzureServicePrincipalSecret = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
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

                    $null = Invoke-SetupAction @installSqlDscServerParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                        # Return $true if none of the above throw.
                        $true
                    } -Scope It -Times 1
                }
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

                    InModuleScope -ScriptBlock {
                        $script:mockDefaultParameters = @{
                            Install = $true
                            AcceptLicensingTerms = $true
                            MediaPath = '\SqlMedia'
                            Role = 'SPI_AS_NewFarm'
                        }
                    }
                }

                Context 'When using parameter Confirm with value $false' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                                $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=SPI_AS_NEWFARM' # cspell: disable-line

                                # Return $true if none of the above throw.
                                $true
                            } -Scope It -Times 1
                        }
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -Force @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                                $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=SPI_AS_NEWFARM' # cspell: disable-line

                                # Return $true if none of the above throw.
                                $true
                            } -Scope It -Times 1
                        }
                    }
                }

                Context 'When using parameter WhatIf' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                        }
                    }
                }
            }

            Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
                @{
                    MockParameterName = 'FarmAccount'
                    MockParameterValue = 'DOMAIN\User'
                    MockExpectedRegEx = '\/FARMACCOUNT="DOMAIN\\User"' # cspell: disable-line
                }
                @{
                    MockParameterName = 'FarmPassword'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx = '\/FARMPASSWORD="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                }
                @{
                    MockParameterName = 'Passphrase'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx = '\/PASSPHRASE="jT7ELPbD2GGuvLmjABDL"' # cspell: disable-line
                }
                @{
                    MockParameterName = 'FarmAdminiPort' # cspell: disable-line
                    MockParameterValue = '18000'
                    MockExpectedRegEx = '\/FARMADMINIPORT=18000' # cspell: disable-line
                }
            ) {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    InModuleScope -ScriptBlock {
                        $script:mockDefaultParameters = @{
                            Install = $true
                            AcceptLicensingTerms = $true
                            MediaPath = '\SqlMedia'
                            Role = 'SPI_AS_NewFarm'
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

                        $null = Invoke-SetupAction @installSqlDscServerParameters

                        Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                            $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                            # Return $true if none of the above throw.
                            $true
                        } -Scope It -Times 1
                    }
                }
            }

            Context 'When specifying sensitive parameter <MockParameterName>' -ForEach @(
                @{
                    MockParameterName = 'FarmPassword'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx = '\/FARMPASSWORD="\*{8}"' # cspell: disable-line
                }
                @{
                    MockParameterName = 'Passphrase'
                    MockParameterValue = ('jT7ELPbD2GGuvLmjABDL' | ConvertTo-SecureString -AsPlainText -Force) # cspell: disable-line
                    MockExpectedRegEx = '\/PASSPHRASE="\*{8}"' # cspell: disable-line
                }
            ) {
                BeforeAll {
                    Mock -CommandName Write-Verbose
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    InModuleScope -ScriptBlock {
                        $script:mockDefaultParameters = @{
                            Install = $true
                            AcceptLicensingTerms = $true
                            MediaPath = '\SqlMedia'
                            Role = 'SPI_AS_NewFarm'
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
                        $null = Invoke-SetupAction @installSqlDscServerParameters -Verbose 4> $null

                        $mockVerboseMessage = $script:localizedData.Invoke_SetupAction_SetupArguments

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
                        } -Scope It -Times 1
                    }
                }
            }
        }

        Context 'When role is ''AllFeatures_WithDefaults''' {
            Context 'When specifying only mandatory parameters' {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    InModuleScope -ScriptBlock {
                        $script:mockDefaultParameters = @{
                            Install = $true
                            AcceptLicensingTerms = $true
                            MediaPath = '\SqlMedia'
                            Role = 'AllFeatures_WithDefaults'
                        }
                    }
                }

                Context 'When using parameter Confirm with value $false' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -Confirm:$false @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                                $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=ALLFEATURES_WITHDEFAULTS' # cspell: disable-line

                                # Return $true if none of the above throw.
                                $true
                            } -Scope It -Times 1
                        }
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -Force @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=Install'
                                $ArgumentList | Should-MatchString -CaseSensitive '\/IACCEPTSQLSERVERLICENSETERMS' # cspell: disable-line
                                $ArgumentList | Should-MatchString -CaseSensitive '\/ROLE=ALLFEATURES_WITHDEFAULTS' # cspell: disable-line

                                # Return $true if none of the above throw.
                                $true
                            } -Scope It -Times 1
                        }
                    }
                }

                Context 'When using parameter WhatIf' {
                    It 'Should call the mock with the correct argument string' {
                        InModuleScope -ScriptBlock {
                            $null = Invoke-SetupAction -WhatIf @mockDefaultParameters

                            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Scope It -Times 0
                        }
                    }
                }
            }

            Context 'When specifying optional parameter <MockParameterName>' -ForEach @(
                @{
                    MockParameterName = 'Features' # cspell: disable-line
                    MockParameterValue = 'SqlEngine', 'RS'
                    MockExpectedRegEx = '\/FEATURES=SQLENGINE,RS' # cspell: disable-line
                }
                @{
                    MockParameterName = 'AddCurrentUserAsSqlAdmin' # cspell: disable-line
                    MockParameterValue = $true
                    MockExpectedRegEx = '\/ADDCURRENTUSERASSQLADMIN=True' # cspell: disable-line
                }
            ) {
                BeforeAll {
                    Mock -CommandName Start-SqlSetupProcess -MockWith {
                        return 0
                    }

                    InModuleScope -ScriptBlock {
                        $script:mockDefaultParameters = @{
                            Install = $true
                            AcceptLicensingTerms = $true
                            MediaPath = '\SqlMedia'
                            Role = 'AllFeatures_WithDefaults'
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

                        $null = Invoke-SetupAction @installSqlDscServerParameters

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
}
