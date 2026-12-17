[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

# cSpell: ignore DSCSQLTEST
Describe 'Connect-SqlDscDatabaseEngine' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        # $previouslyErrorViewPreference = $ErrorView
        # $ErrorView = 'DetailedView'
        # $Error.Clear()
    }

    # AfterAll {
    #     $ErrorView = $previouslyErrorViewPreference

    #     Write-Verbose -Message ('Error count: {0}' -f $Error.Count) -Verbose
    #     Write-Verbose -Message ($Error | Out-String) -Verbose
    # }

    Context 'When connecting to the default instance impersonating a Windows user' {
        BeforeAll {
            # Starting the default instance SQL Server service prior to running tests.
            Start-Service -Name 'MSSQLSERVER' -Verbose -ErrorAction 'Stop'
        }

        AfterAll {
            # Stop the default instance SQL Server service to save memory on the build worker.
            Stop-Service -Name 'MSSQLSERVER' -Verbose -ErrorAction 'Stop'
        }

        It 'Should have the default instance SQL Server service started' {
            $getServiceResult = Get-Service -Name 'MSSQLSERVER' -ErrorAction 'Stop'

            $getServiceResult.Status | Should-Be 'Running'
        }

        Context 'When impersonating a Windows user' {
            It 'Should return the correct result' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    Credential  = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Verbose     = $true
                    ErrorAction = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }
    }

    Context 'When connecting to a named instance' {
        It 'Should have the named instance SQL Server service started' {
            $getServiceResult = Get-Service -Name 'MSSQL$DSCSQLTEST' -ErrorAction 'Stop'

            $getServiceResult.Status | Should-Be 'Running'
        }

        Context 'When impersonating a Windows user' {
            It 'Should return the correct result' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }

        Context 'When using a SQL login' {
            It 'Should return the correct result' {
                $sqlAdministratorUserName = 'sa'
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST' # cSpell: disable-line
                    LoginType    = 'SqlLogin'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }

        Context 'When using Encrypt parameter' {
            It 'Should enable EncryptConnection property on the ConnectionContext' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Encrypt      = $true
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'
                $sqlServerObject.ConnectionContext.EncryptConnection | Should-BeTrue

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }

            It 'Should not enable EncryptConnection property when Encrypt parameter is not used' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'
                $sqlServerObject.ConnectionContext.EncryptConnection | Should-BeFalse

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }

        Context 'When using Protocol parameter' {
            It 'Should connect using TCP/IP protocol' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Protocol     = 'tcp'
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }

        Context 'When using Port parameter' {
            BeforeAll {
                # Get the actual TCP port for the DSCSQLTEST instance
                $ipAllAddress = Get-SqlDscServerProtocolTcpIp -InstanceName 'DSCSQLTEST' -IpAddressGroup 'IPAll'
                $script:tcpPort = $ipAllAddress.IPAddressProperties['TcpPort'].Value

                if ([System.String]::IsNullOrEmpty($script:tcpPort))
                {
                    # If static port is not configured, get the dynamic port
                    $script:tcpPort = $ipAllAddress.IPAddressProperties['TcpDynamicPorts'].Value
                }

                Write-Verbose -Message ('Using TCP port: {0}' -f $script:tcpPort) -Verbose
            }

            It 'Should connect using specific port' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Port         = [System.UInt16] $script:tcpPort
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }

            It 'Should connect using both Protocol and Port' {
                $sqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
                $sqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

                $connectSqlDscDatabaseEngineParameters = @{
                    InstanceName = 'DSCSQLTEST'
                    Credential   = [System.Management.Automation.PSCredential]::new($sqlAdministratorUserName, $sqlAdministratorPassword)
                    Protocol     = 'tcp'
                    Port         = [System.UInt16] $script:tcpPort
                    Verbose      = $true
                    ErrorAction  = 'Stop'
                }

                $sqlServerObject = Connect-SqlDscDatabaseEngine @connectSqlDscDatabaseEngineParameters

                $sqlServerObject.Status.ToString() | Should-MatchString '^Online$'

                Disconnect-SqlDscDatabaseEngine -ServerObject $sqlServerObject
            }
        }
    }
}
