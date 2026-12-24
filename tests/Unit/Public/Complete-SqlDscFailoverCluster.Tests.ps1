[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Complete-SqlDscFailoverCluster' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Complete-SqlDscFailoverCluster').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Complete-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-ProductKey] <string>] [[-ASBackupDir] <string>] [[-ASCollation] <string>] [[-ASConfigDir] <string>] [[-ASDataDir] <string>] [[-ASLogDir] <string>] [[-ASTempDir] <string>] [[-ASServerMode] <string>] [[-ASSysAdminAccounts] <string[]>] [-InstallSqlDataDir] <string> [[-SqlBackupDir] <string>] [[-SecurityMode] <string>] [[-SAPwd] <securestring>] [[-SqlCollation] <string>] [-SqlSysAdminAccounts] <string[]> [[-SqlTempDbDir] <string>] [[-SqlTempDbLogDir] <string>] [[-SqlTempDbFileCount] <ushort>] [[-SqlTempDbFileSize] <ushort>] [[-SqlTempDbFileGrowth] <ushort>] [[-SqlTempDbLogFileSize] <ushort>] [[-SqlTempDbLogFileGrowth] <ushort>] [[-SqlUserDbDir] <string>] [[-SqlUserDbLogDir] <string>] [[-RsInstallMode] <string>] [[-FailoverClusterGroup] <string>] [[-FailoverClusterDisks] <string[]>] [-FailoverClusterNetworkName] <string> [-FailoverClusterIPAddresses] <string[]> [[-Timeout] <uint>] [-Enu] [-ASProviderMSOLAP] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Complete-SqlDscFailoverCluster'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-MediaPath] <string> [-InstanceName] <string> [[-ProductKey] <string>] [[-ASBackupDir] <string>] [[-ASCollation] <string>] [[-ASConfigDir] <string>] [[-ASDataDir] <string>] [[-ASLogDir] <string>] [[-ASTempDir] <string>] [[-ASServerMode] <string>] [[-ASSysAdminAccounts] <string[]>] [-InstallSqlDataDir] <string> [[-SqlBackupDir] <string>] [[-SecurityMode] <string>] [[-SAPwd] <securestring>] [[-SqlCollation] <string>] [-SqlSysAdminAccounts] <string[]> [[-SqlTempDbDir] <string>] [[-SqlTempDbLogDir] <string>] [[-SqlTempDbFileCount] <uint16>] [[-SqlTempDbFileSize] <uint16>] [[-SqlTempDbFileGrowth] <uint16>] [[-SqlTempDbLogFileSize] <uint16>] [[-SqlTempDbLogFileGrowth] <uint16>] [[-SqlUserDbDir] <string>] [[-SqlUserDbLogDir] <string>] [[-RsInstallMode] <string>] [[-FailoverClusterGroup] <string>] [[-FailoverClusterDisks] <string[]>] [-FailoverClusterNetworkName] <string> [-FailoverClusterIPAddresses] <string[]> [[-Timeout] <uint32>] [-Enu] [-ASProviderMSOLAP] [-ConfirmIPDependencyChange] [-ProductCoveredBySA] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        $mockCmdletBinding = (Get-Command -Name 'Complete-SqlDscFailoverCluster').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Complete-SqlDscFailoverCluster'
            MockParameterName  = 'ASServerMode'
            MockExpectedValues = @('Multidimensional', 'PowerPivot', 'Tabular')
        }
        @{
            MockCommandName    = 'Complete-SqlDscFailoverCluster'
            MockParameterName  = 'SecurityMode'
            MockExpectedValues = @('SQL')
        }
        @{
            MockCommandName    = 'Complete-SqlDscFailoverCluster'
            MockParameterName  = 'RsInstallMode'
            MockExpectedValues = @('SharePointFilesOnlyMode', 'DefaultNativeMode', 'FilesOnlyMode')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Complete-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Complete-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
        @{
            MockCommandName   = 'Complete-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbLogFileSize'
            MockMinimum       = 4
            MockMaximum       = 262144
        }
        @{
            MockCommandName   = 'Complete-SqlDscFailoverCluster'
            MockParameterName = 'SqlTempDbLogFileGrowth'
            MockMinimum       = 0
            MockMaximum       = 1024
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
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

                $mockDefaultParameters = @{
                    MediaPath                  = '\SqlMedia'
                    InstanceName               = 'INSTANCE'
                    SqlSysAdminAccounts        = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                    InstallSqlDataDir          = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                    FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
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
                    $null = { Complete-SqlDscFailoverCluster -Force @mockDefaultParameters } |
                        Should-Throw -ExceptionMessage 'Setup failed to start'
                }
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mock with the correct argument string' {
                    Complete-SqlDscFailoverCluster -Confirm:$false @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteFailoverCluster'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mock with the correct argument string' {
                    Complete-SqlDscFailoverCluster -Force @mockDefaultParameters

                    Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                        $ArgumentList | Should-MatchString -CaseSensitive '\/ACTION=CompleteFailoverCluster'
                        $ArgumentList | Should-MatchString -CaseSensitive '\/SQLSYSADMINACCOUNTS="DOMAIN\\User" "COMPANY\\SQL Administrators"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTALLSQLDATADIR="C:\\Program Files\\Microsoft SQL Server\\MSSQL13.INST2016\\MSSQL\\Data"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/INSTANCENAME="INSTANCE"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive '\/FAILOVERCLUSTERNETWORKNAME="TESTCLU01A"' # cspell: disable-line
                        $ArgumentList | Should-MatchString -CaseSensitive ([System.Text.RegularExpressions.Regex]::Escape('/FAILOVERCLUSTERIPADDRESSES="IPv4;172.16.0.0;ClusterNetwork1;172.31.255.255" "IPv6;2001:db8:23:1002:20f:1fff:feff:b3a3;ClusterNetwork2" "IPv6;DHCP;ClusterNetwork3" "IPv4;DHCP;ClusterNetwork4"')) # cspell: disable-line

                        # Return $true if none of the above throw.
                        $true
                    } -Times 1 -Scope It
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should call the mock with the correct argument string' {
                    Complete-SqlDscFailoverCluster -WhatIf @mockDefaultParameters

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
                MockParameterName  = 'ProductKey'
                MockParameterValue = '22222-00000-00000-00000-00000'
                MockExpectedRegEx  = '\/PID="22222-00000-00000-00000-00000"'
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
                MockParameterName  = 'RsInstallMode'
                MockParameterValue = 'FilesOnlyMode'
                MockExpectedRegEx  = '\/RSINSTALLMODE="FilesOnlyMode"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FailoverClusterGroup'
                MockParameterValue = 'TESTCLU01A' # cspell: disable-line
                MockExpectedRegEx  = '\/FAILOVERCLUSTERGROUP="TESTCLU01A"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FailoverClusterGroup'
                MockParameterValue = 'TESTCLU01A' # cspell: disable-line
                MockExpectedRegEx  = '\/FAILOVERCLUSTERGROUP="TESTCLU01A"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FailoverClusterDisks'
                # This is the failover cluster resource name.
                MockParameterValue = @(
                    'SysData'
                )
                MockExpectedRegEx  = '\/FAILOVERCLUSTERDISKS="SysData"' # cspell: disable-line
            }
            @{
                MockParameterName  = 'FailoverClusterDisks'
                # This is the failover cluster resource names.
                MockParameterValue = @(
                    'Backup'
                    'SysData'
                    'TempDbData'
                    'TempDbLogs'
                    'UserData'
                    'UserLogs'
                )
                MockExpectedRegEx  = '\/FAILOVERCLUSTERDISKS="Backup;SysData;TempDbData;TempDbLogs;UserData;UserLogs"' # cspell: disable-line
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
                    MediaPath                  = '\SqlMedia'
                    InstanceName               = 'INSTANCE'
                    SqlSysAdminAccounts        = 'DOMAIN\User', 'COMPANY\SQL Administrators'
                    InstallSqlDataDir          = 'C:\Program Files\Microsoft SQL Server\MSSQL13.INST2016\MSSQL\Data'
                    FailoverClusterNetworkName = 'TESTCLU01A' # cspell: disable-line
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
                $completeSqlDscFailoverClusterParameters = $mockDefaultParameters.Clone()
            }

            It 'Should call the mock with the correct argument string' {
                $completeSqlDscFailoverClusterParameters.$MockParameterName = $MockParameterValue

                Complete-SqlDscFailoverCluster @completeSqlDscFailoverClusterParameters

                Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -ParameterFilter {
                    $ArgumentList | Should-MatchString -CaseSensitive $MockExpectedRegEx

                    # Return $true if none of the above throw.
                    $true
                } -Times 1 -Scope It
            }
        }
    }
}
