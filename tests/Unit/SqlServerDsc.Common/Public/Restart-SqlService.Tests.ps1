<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()


Describe 'SqlServerDsc.Common\Restart-SqlService' -Tag 'RestartSqlService' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Stubs for cross-platform testing.
            function script:Get-Service
            {
                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }

            function script:Restart-Service
            {
                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }

            function script:Start-Service
            {
                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }
        }
    }

    AfterAll {
        InModuleScope -ScriptBlock {
            # Remove stubs that was used for cross-platform testing.
            Remove-Item -Path function:Get-Service
            Remove-Item -Path function:Restart-Service
            Remove-Item -Path function:Start-Service
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Restart-SqlService').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
            @{
                MockCommandName        = 'Restart-SqlService'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerName] <string> [[-InstanceName] <string>] [[-Timeout] <uint>] [[-OwnerNode] <string[]>] [-SkipClusterCheck] [-SkipWaitForOnline] [<CommonParameters>]'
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
                MockCommandName        = 'Restart-SqlService'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerName] <string> [[-InstanceName] <string>] [[-Timeout] <uint32>] [[-OwnerNode] <string[]>] [-SkipClusterCheck] [-SkipWaitForOnline] [<CommonParameters>]'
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
    }

    Context 'Restart-SqlService standalone instance' {
        Context 'When the Windows services should be restarted' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return @{
                        Name        = 'MSSQLSERVER'
                        ServiceName = 'MSSQLSERVER'
                        Status      = 'Online'
                        IsClustered = $false
                    }
                }

                Mock -CommandName Get-Service -MockWith {
                    return @{
                        Name              = 'MSSQLSERVER'
                        DisplayName       = 'Microsoft SQL Server (MSSQLSERVER)'
                        DependentServices = @(
                            @{
                                Name              = 'SQLSERVERAGENT'
                                DisplayName       = 'SQL Server Agent (MSSQLSERVER)'
                                Status            = 'Running'
                                DependentServices = @()
                            }
                        )
                    }
                }

                Mock -CommandName Restart-Service
                Mock -CommandName Start-Service
                Mock -CommandName Restart-SqlClusterService -ModuleName $subModuleName
            }

            It 'Should restart SQL Service and running SQL Agent service' {
                $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -ErrorAction 'Stop'

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    <#
                        Make sure we assert just the first call to Connect-SQL.

                        Due to issue https://github.com/pester/Pester/issues/1542
                        we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $false`.
                    #>
                    $ErrorAction -ne 'SilentlyContinue'
                } -Scope It -Times 1

                Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -Scope It -Times 0
                Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 1
            }

            Context 'When skipping the cluster check' {
                It 'Should restart SQL Service and running SQL Agent service' {
                    $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -SkipClusterCheck -ErrorAction 'Stop'

                    Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                        <#
                            Make sure we assert just the first call to Connect-SQL.

                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $false`.
                        #>
                        $ErrorAction -ne 'SilentlyContinue'
                    } -Scope It -Times 0

                    Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -Scope It -Times 0
                    Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 1
                }
            }

            Context 'When skipping the online check' {
                It 'Should restart SQL Service and running SQL Agent service and not wait for the SQL Server instance to come back online' {
                    $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -SkipWaitForOnline -ErrorAction 'Stop'

                    Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                        <#
                            Make sure we assert just the first call to Connect-SQL.

                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $false`.
                        #>
                        $ErrorAction -ne 'SilentlyContinue'
                    } -Scope It -Times 1

                    Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                        <#
                            Make sure we assert the second call to Connect-SQL

                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $true`.
                        #>
                        $ErrorAction -eq 'SilentlyContinue'
                    } -Scope It -Times 0

                    Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -Scope It -Times 0
                    Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the SQL Server instance is a Failover Cluster instance' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return @{
                        Name        = 'MSSQLSERVER'
                        ServiceName = 'MSSQLSERVER'
                        Status      = 'Online'
                        IsClustered = $true
                    }
                }

                Mock -CommandName Get-Service
                Mock -CommandName Restart-Service
                Mock -CommandName Start-Service
                Mock -CommandName Restart-SqlClusterService -ModuleName $subModuleName
            }

            It 'Should just call Restart-SqlClusterService to restart the SQL Server cluster instance' {
                $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -ErrorAction 'Stop'

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    <#
                        Make sure we assert just the first call to Connect-SQL.

                        Due to issue https://github.com/pester/Pester/issues/1542
                        we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $false`.
                    #>
                    $ErrorAction -ne 'SilentlyContinue'
                } -Scope It -Times 1

                Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -Scope It -Times 1
                Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 0
            }

            Context 'When passing the Timeout value' {
                It 'Should just call Restart-SqlClusterService with the correct parameter' {
                    $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -Timeout 120 -ErrorAction 'Stop'

                    Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -ParameterFilter {
                        <#
                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('Timeout') -eq $true`.
                        #>
                        $null -ne $Timeout
                    } -Scope It -Times 1
                }
            }

            Context 'When passing the OwnerNode value' {
                It 'Should just call Restart-SqlClusterService with the correct parameter' {
                    $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -OwnerNode @('TestNode') -ErrorAction 'Stop'

                    Should-Invoke -CommandName Restart-SqlClusterService -Exactly -ModuleName $subModuleName -ParameterFilter {
                        <#
                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('OwnerNode') -eq $true`.
                        #>
                        $null -ne $OwnerNode
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When the Windows services should be restarted but there is not SQL Agent service' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return @{
                        Name         = 'NOAGENT'
                        InstanceName = 'NOAGENT'
                        ServiceName  = 'NOAGENT'
                        Status       = 'Online'
                    }
                }

                Mock -CommandName Get-Service -MockWith {
                    return @{
                        Name              = 'MSSQL$NOAGENT'
                        DisplayName       = 'Microsoft SQL Server (NOAGENT)'
                        DependentServices = @()
                    }
                }

                Mock -CommandName Restart-Service
                Mock -CommandName Start-Service
                Mock -CommandName Restart-SqlClusterService -ModuleName $subModuleName
            }

            It 'Should restart SQL Service and not try to restart missing SQL Agent service' {
                $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'NOAGENT' -SkipClusterCheck -ErrorAction 'Stop'

                Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 0
            }
        }

        Context 'When the Windows services should be restarted but the SQL Agent service is stopped' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return @{
                        Name         = 'STOPPEDAGENT'
                        InstanceName = 'STOPPEDAGENT'
                        ServiceName  = 'STOPPEDAGENT'
                        Status       = 'Online'
                    }
                }

                Mock -CommandName Get-Service -MockWith {
                    return @{
                        Name              = 'MSSQL$STOPPEDAGENT'
                        DisplayName       = 'Microsoft SQL Server (STOPPEDAGENT)'
                        DependentServices = @(
                            @{
                                Name              = 'SQLAGENT$STOPPEDAGENT'
                                DisplayName       = 'SQL Server Agent (STOPPEDAGENT)'
                                Status            = 'Stopped'
                                DependentServices = @()
                            }
                        )
                    }
                }

                Mock -CommandName Restart-Service
                Mock -CommandName Start-Service
                Mock -CommandName Restart-SqlClusterService -ModuleName $subModuleName
            }

            It 'Should restart SQL Service and not try to restart stopped SQL Agent service' {
                $null = Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'STOPPEDAGENT' -SkipClusterCheck -ErrorAction 'Stop'

                Should-Invoke -CommandName Get-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Restart-Service -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Start-Service -Exactly -Scope It -Times 0
            }
        }

        Context 'When it fails to connect to the instance within the timeout period' {
            Context 'When the connection throws an exception' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        # Using SilentlyContinue to not show the errors in the Pester output.
                        Write-Error -Message 'Mock connection error' -ErrorAction 'SilentlyContinue'
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @{
                            Name              = 'MSSQLSERVER'
                            DisplayName       = 'Microsoft SQL Server (MSSQLSERVER)'
                            DependentServices = @(
                                @{
                                    Name              = 'SQLSERVERAGENT'
                                    DisplayName       = 'SQL Server Agent (MSSQLSERVER)'
                                    Status            = 'Running'
                                    DependentServices = @()
                                }
                            )
                        }
                    }

                    Mock -CommandName Restart-Service
                    Mock -CommandName Start-Service
                }

                It 'Should wait for timeout before throwing error message' {
                    $mockLocalizedString = InModuleScope -ScriptBlock {
                        $localizedData.FailedToConnectToInstanceTimeout
                    }

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        ($mockLocalizedString -f (Get-ComputerName), 'MSSQLSERVER', 4) + '*Mock connection error*'
                    )

                    $mockErrorMessage.Exception.Message | Should-BeTruthy

                    $null = {
                        Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -Timeout 4 -SkipClusterCheck
                    } | Should-Throw -ExceptionMessage $mockErrorMessage

                    <#
                        Not using -Exactly to handle when CI is slower, result is
                        that there are 3 calls to Connect-SQL.
                    #>
                    Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                        <#
                            Make sure we assert the second call to Connect-SQL

                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $true`.
                        #>
                        $ErrorAction -eq 'SilentlyContinue'
                    } -Scope It -Times 2
                }
            }

            Context 'When the Status returns offline' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        return @{
                            Name         = 'MSSQLSERVER'
                            InstanceName = ''
                            ServiceName  = 'MSSQLSERVER'
                            Status       = 'Offline'
                        }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @{
                            Name              = 'MSSQLSERVER'
                            DisplayName       = 'Microsoft SQL Server (MSSQLSERVER)'
                            DependentServices = @(
                                @{
                                    Name              = 'SQLSERVERAGENT'
                                    DisplayName       = 'SQL Server Agent (MSSQLSERVER)'
                                    Status            = 'Running'
                                    DependentServices = @()
                                }
                            )
                        }
                    }

                    Mock -CommandName Restart-Service
                    Mock -CommandName Start-Service
                }

                It 'Should wait for timeout before throwing error message' {
                    $mockLocalizedString = InModuleScope -ScriptBlock {
                        $localizedData.FailedToConnectToInstanceTimeout
                    }

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        $mockLocalizedString -f (Get-ComputerName), 'MSSQLSERVER', 4
                    )

                    $mockErrorMessage.Exception.Message | Should-BeTruthy

                    $null = {
                        Restart-SqlService -ServerName (Get-ComputerName) -InstanceName 'MSSQLSERVER' -Timeout 4 -SkipClusterCheck
                    } | Should-Throw -ExceptionMessage $mockErrorMessage

                    <#
                        Not using -Exactly to handle when CI is slower, result is
                        that there are 3 calls to Connect-SQL.
                    #>
                    Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                        <#
                            Make sure we assert the second call to Connect-SQL

                            Due to issue https://github.com/pester/Pester/issues/1542
                            we cannot use `$PSBoundParameters.ContainsKey('ErrorAction') -eq $true`.
                        #>
                        $ErrorAction -eq 'SilentlyContinue'
                    } -Scope It -Times 2
                }
            }
        }
    }
}
