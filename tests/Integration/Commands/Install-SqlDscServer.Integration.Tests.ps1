[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Install-SqlDscServer' -Tag 'Integration_SQL2022_Servicing' -Skip:(-not $env:SERVICING_SUITE) {
    Context 'When installing an unpatched SQL Server 2022 instance for servicing' {
        BeforeAll {
            $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
            $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
        }

        AfterAll {
            if ($env:IsoImagePath)
            {
                $null = Dismount-DiskImage -ImagePath $env:IsoImagePath -ErrorAction 'Stop'
                Remove-Item -LiteralPath $env:IsoImagePath -Force -ErrorAction 'Stop'
            }
        }

        It 'Should install and start the RTM build without a pending restart' {
            InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

            $identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()

            try
            {
                $agentAccount = $identity.Name
            }
            finally
            {
                $identity.Dispose()
            }

            # The LCM runs as Local System. Commands and DSC v3 use the agent account.
            $installParameters = @{
                Install              = $true
                AcceptLicensingTerms = $true
                InstanceName         = $env:SQLSERVICING_INSTANCE
                Features             = @('SQLENGINE')
                SqlSysAdminAccounts  = @($agentAccount, 'NT AUTHORITY\SYSTEM')
                UpdateEnabled        = $false
                MediaPath            = $env:IsoDrivePath
                Force                = $true
                ErrorAction          = 'Stop'
            }

            $null = Install-SqlDscServer @installParameters

            # Collect only Setup logs from updates after the RTM installation.
            $startTicks = [System.DateTime]::UtcNow.Ticks
            Write-Information -MessageData "##vso[task.setvariable variable=ServicingStartTicks]$startTicks" -InformationAction 'Continue'

            InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

            $expectedBuild = @{
                InstanceName            = $env:SQLSERVICING_INSTANCE
                ExpectedVersion         = '16.0.1000.6'
                ExpectedServicingBranch = 'Rtm'
            }

            Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'
        }
    }
}

# cSpell: ignore SQLSERVERAGENT, DSCSQLTEST
Describe 'Install-SqlDscServer' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        $computerName = Get-ComputerName
    }

    Context 'When using Install parameter set' {
        Context 'When installing database engine default instance' {
            It 'Should run the command without throwing' {
                # Set splatting parameters for Install-SqlDscServer
                $installSqlDscServerParameters = @{
                    Install               = $true
                    AcceptLicensingTerms  = $true
                    InstanceName          = 'MSSQLSERVER'
                    Features              = 'SQLENGINE'
                    SqlSysAdminAccounts   = @(
                        ('{0}\SqlAdmin' -f $computerName)
                    )
                    SqlSvcAccount         = '{0}\svc-SqlPrimary' -f $computerName
                    SqlSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                    SqlSvcStartupType     = 'Automatic'
                    AgtSvcAccount         = '{0}\svc-SqlAgentPri' -f $computerName
                    AgtSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                    AgtSvcStartupType     = 'Automatic'
                    BrowserSvcStartupType = 'Automatic'
                    SecurityMode          = 'SQL'
                    SAPwd                 = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                    SqlCollation          = 'Finnish_Swedish_CI_AS'
                    InstallSharedDir      = 'C:\Program Files\Microsoft SQL Server'
                    InstallSharedWOWDir   = 'C:\Program Files (x86)\Microsoft SQL Server'
                    NpEnabled             = $true
                    TcpEnabled            = $true
                    MediaPath             = $env:IsoDrivePath
                    Verbose               = $true
                    ErrorAction           = 'Stop'
                    Force                 = $true
                }

                $null = Install-SqlDscServer @installSqlDscServerParameters

                # <#
                #     Fails with the following error message:

                #     VERBOSE:   Exit code (Decimal):           -2068774911
                #     VERBOSE:   Exit facility code:            1201
                #     VERBOSE:   Exit error code:               1
                #     VERBOSE:   Exit message:                  There was an error generating the XML document.

                #     Searches points to a permission issue, but the user has been
                #     granted the local administrator permissions. But code be
                #     Searches also points to user right SeEnableDelegationPrivilege
                #     which was not evaluated if it was set correctly or even needed.
                # #>
                # $installScriptBlock = {
                #     param
                #     (
                #         [Parameter(Mandatory = $true)]
                #         [System.String]
                #         $IsoDrivePath,

                #         [Parameter(Mandatory = $true)]
                #         [System.String]
                #         $ComputerName,

                #         [Parameter(Mandatory = $true)]
                #         [System.String]
                #         $ModulePath
                #     )

                #     Write-Verbose -Message ('Running install as user ''{0}''.' -f $env:UserName) -Verbose

                #     Import-Module -Name $ModulePath -Force -ErrorAction 'Stop'

                #     # Set splatting parameters for Install-SqlDscServer
                #     $installSqlDscServerParameters = @{
                #         Install               = $true
                #         AcceptLicensingTerms  = $true
                #         InstanceName          = 'MSSQLSERVER'
                #         Features              = 'SQLENGINE'
                #         SqlSysAdminAccounts   = @(
                #             ('{0}\SqlAdmin' -f $ComputerName)
                #         )
                #         SqlSvcAccount         = '{0}\svc-SqlPrimary' -f $ComputerName
                #         SqlSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                #         SqlSvcStartupType     = 'Automatic'
                #         AgtSvcAccount         = '{0}\svc-SqlAgentPri' -f $ComputerName
                #         AgtSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                #         AgtSvcStartupType     = 'Automatic'
                #         BrowserSvcStartupType = 'Automatic'
                #         SecurityMode          = 'SQL'
                #         SAPwd                 = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                #         SqlCollation          = 'Finnish_Swedish_CI_AS'
                #         InstallSharedDir      = 'C:\Program Files\Microsoft SQL Server'
                #         InstallSharedWOWDir   = 'C:\Program Files (x86)\Microsoft SQL Server'
                #         NpEnabled             = $true
                #         TcpEnabled            = $true
                #         MediaPath             = $IsoDrivePath
                #         Verbose               = $true
                #         ErrorAction           = 'Stop'
                #         Force                 = $true
                #     }

                #     Install-SqlDscServer @installSqlDscServerParameters
                # }

                # $invokeCommandUsername = '{0}\SqlInstall' -f $ComputerName
                # $invokeCommandPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                # $invokeCommandCredential = New-Object System.Management.Automation.PSCredential ($invokeCommandUsername, $invokeCommandPassword)

                # # Runs command as SqlInstall user.
                # Invoke-Command -ComputerName 'localhost' -Credential $invokeCommandCredential -ScriptBlock $installScriptBlock -ArgumentList @(
                #     $env:IsoDrivePath, # Already set by the prerequisites tests
                #     (Get-ComputerName),
                #     $modulePath
                # )
            }

            It 'Should have installed the SQL Server database engine' {
                # Validate the SQL Server installation
                $sqlServerService = Get-Service -Name 'MSSQLSERVER'

                $sqlServerService | Should-BeTruthy
                $sqlServerService.Status | Should-Be 'Running'
            }

            It 'Should stop the default instance SQL Server service' {
                # Stop the default instance SQL Server service to save memory on the build worker.
                $stopServiceResult = Stop-Service -Name 'MSSQLSERVER' -Force -PassThru -Verbose -ErrorAction 'Stop'

                write-verbose -Message ($stopServiceResult | Out-String) -Verbose

                (
                    <#
                        Filter services. This will also have stopped the dependent
                        service 'SQLSERVERAGENT'
                    #>
                    $stopServiceResult |
                        Where-Object -FilterScript { $_.Name -eq 'MSSQLSERVER'}
                ).Status | Should-Be 'Stopped'
            }
        }

        Context 'When installing database engine named instance' {
            # BeforeAll {
            #     # Get the built SqlServerDsc module path.
            #     $modulePath = Split-Path -Parent -Path (Get-Module -name SqlServerDsc -ListAvailable).ModuleBase
            # }

            It 'Should run the command without throwing' {
                # Set splatting parameters for Install-SqlDscServer
                $installSqlDscServerParameters = @{
                    Install               = $true
                    AcceptLicensingTerms  = $true
                    InstanceName          = 'DSCSQLTEST'
                    Features              = 'SQLENGINE'
                    SqlSysAdminAccounts   = @(
                        ('{0}\SqlAdmin' -f $computerName)
                    )
                    SqlSvcAccount         = '{0}\svc-SqlPrimary' -f $computerName
                    SqlSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                    SqlSvcStartupType     = 'Automatic'
                    AgtSvcAccount         = '{0}\svc-SqlAgentPri' -f $computerName
                    AgtSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                    AgtSvcStartupType     = 'Automatic'
                    BrowserSvcStartupType = 'Automatic'
                    SecurityMode          = 'SQL'
                    SAPwd                 = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                    SqlCollation          = 'Finnish_Swedish_CI_AS'
                    InstallSharedDir      = 'C:\Program Files\Microsoft SQL Server'
                    InstallSharedWOWDir   = 'C:\Program Files (x86)\Microsoft SQL Server'
                    NpEnabled             = $true
                    TcpEnabled            = $true
                    MediaPath             = $env:IsoDrivePath
                    Verbose               = $true
                    ErrorAction           = 'Stop'
                    Force                 = $true
                }

                $null = Install-SqlDscServer @installSqlDscServerParameters

                # {
                #     <#
                #         Fails with the following error message:

                #         VERBOSE:   Exit code (Decimal):           -2068774911
                #         VERBOSE:   Exit facility code:            1201
                #         VERBOSE:   Exit error code:               1
                #         VERBOSE:   Exit message:                  There was an error generating the XML document.

                #         Searches points to a permission issue, but the user has been
                #         granted the local administrator permissions. But code be
                #         Searches also points to user right SeEnableDelegationPrivilege
                #         which was not evaluated if it was set correctly or even needed.
                #     #>
                #     $installScriptBlock = {
                #         param
                #         (
                #             [Parameter(Mandatory = $true)]
                #             [System.String]
                #             $IsoDrivePath,

                #             [Parameter(Mandatory = $true)]
                #             [System.String]
                #             $ComputerName,

                #             [Parameter(Mandatory = $true)]
                #             [System.String]
                #             $ModulePath
                #         )

                #         Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

                #         Import-Module -Name $ModulePath -Force -ErrorAction 'Stop'

                #         # Set splatting parameters for Install-SqlDscServer
                #         $installSqlDscServerParameters = @{
                #             Install               = $true
                #             AcceptLicensingTerms  = $true
                #             InstanceName          = 'DSCSQLTEST' # cSpell: disable-line
                #             Features              = 'SQLENGINE'
                #             SqlSysAdminAccounts   = @(
                #                 ('{0}\SqlAdmin' -f $ComputerName)
                #             )
                #             SqlSvcAccount         = '{0}\svc-SqlPrimary' -f $ComputerName
                #             SqlSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                #             SqlSvcStartupType     = 'Automatic'
                #             AgtSvcAccount         = '{0}\svc-SqlAgentPri' -f $ComputerName
                #             AgtSvcPassword        = ConvertTo-SecureString -String 'yig-C^Equ3' -AsPlainText -Force
                #             AgtSvcStartupType     = 'Automatic'
                #             BrowserSvcStartupType = 'Automatic'
                #             SecurityMode          = 'SQL'
                #             SAPwd                 = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                #             SqlCollation          = 'Finnish_Swedish_CI_AS'
                #             InstallSharedDir      = 'C:\Program Files\Microsoft SQL Server'
                #             InstallSharedWOWDir   = 'C:\Program Files (x86)\Microsoft SQL Server'
                #             NpEnabled             = $true
                #             TcpEnabled            = $true
                #             MediaPath             = $IsoDrivePath
                #             Verbose               = $true
                #             ErrorAction           = 'Stop'
                #             Force                 = $true
                #         }

                #         Install-SqlDscServer @installSqlDscServerParameters
                #     }

                #     $invokeCommandUsername = 'SqlInstall' # Using computer name as NetBIOS name throw exception.
                #     $invokeCommandPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                #     $invokeCommandCredential = New-Object System.Management.Automation.PSCredential ($invokeCommandUsername, $invokeCommandPassword)

                #     # Runs command as SqlInstall user.
                #     Invoke-Command -ComputerName 'localhost' -Credential $invokeCommandCredential -ScriptBlock $installScriptBlock -ArgumentList @(
                #         $env:IsoDrivePath, # Already set by the prerequisites tests
                #         (Get-ComputerName),
                #         $modulePath
                #     )
                # } | Should -Not -Throw
            }

            It 'Should have installed the SQL Server database engine' {
                # Validate the SQL Server installation
                $sqlServerService = Get-Service -Name 'MSSQL$DSCSQLTEST'

                $sqlServerService | Should-BeTruthy
                $sqlServerService.Status | Should-Be 'Running'
            }

            It 'Should leave the named instance SQL Server service running for subsequent tests' {
                # Leave the named instance SQL Server service running to avoid start/stop overhead in subsequent tests.
                # The service will be stopped later in the test pipeline after all tests that require it have completed.
                $sqlServerService = Get-Service -Name 'MSSQL$DSCSQLTEST' -ErrorAction 'Stop'

                $sqlServerService.Status | Should-Be 'Running'

                Write-Verbose -Message 'MSSQL$DSCSQLTEST service left running for subsequent integration tests to improve performance' -Verbose
            }
        }

        # # Enable this to debugging the last installation by output the Summary.txt.
        # # Currently there seems impossible to run this only when an It-block fails.
        # Context 'Output the Summary.txt log file' {
        #     BeforeAll {
        #         <#
        #             .SYNOPSIS
        #                 This function will output the Setup Bootstrap Summary.txt log file.

        #             .DESCRIPTION
        #                 This function will output the Summary.txt log file, this is to be
        #                 able to debug any problems that potentially occurred during setup.
        #                 This will pick up the newest Summary.txt log file, so any
        #                 other log files will be ignored (AppVeyor build worker has
        #                 SQL Server instances installed by default).
        #                 This code is meant to work regardless what SQL Server
        #                 major version is used for the integration test.
        #         #>
        #         function Show-SqlBootstrapLog
        #         {
        #             [CmdletBinding()]
        #             param
        #             (
        #             )

        #             $summaryLogPath = Get-ChildItem -Path 'C:\Program Files\Microsoft SQL Server\**\Setup Bootstrap\Log\Summary.txt' |
        #                 Sort-Object -Property LastWriteTime -Descending |
        #                 Select-Object -First 1

        #             $summaryLog = Get-Content $summaryLogPath

        #             Write-Verbose -Message $('-' * 80) -Verbose
        #             Write-Verbose -Message 'Summary.txt' -Verbose
        #             Write-Verbose -Message $('-' * 80) -Verbose

        #             $summaryLog | ForEach-Object -Process {
        #                 Write-Verbose $_ -Verbose
        #             }

        #             Write-Verbose -Message $('-' * 80) -Verbose
        #         }
        #     }

        #     It 'Should output the Summary.txt log file' {
        #         Show-SqlBootstrapLog
        #     }
        # }
    }
}
