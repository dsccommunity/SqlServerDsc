[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscTraceFlag' -Tag 'Public' {
    Context 'When the named instance does not exist' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService
        }

        It 'Should stop even if the caller suppresses non-terminating errors' {
            $null = { Get-SqlDscTraceFlag -InstanceName 'Missing' -ErrorAction 'SilentlyContinue' } |
                Should-Throw -FullyQualifiedErrorId 'GSDSP0001,Get-SqlDscTraceFlag'
        }
    }

    Context 'When Get-SqlDscStartupParameter fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscStartupParameter -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscTraceFlag -InstanceName 'Missing' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Get-SqlDscTraceFlag').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            $null = { Get-SqlDscTraceFlag -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When no trace flag exist' {
        BeforeAll {
            Mock -CommandName Get-SqlDscStartupParameter -MockWith {
                return @{
                    TraceFlag = @()
                }
            }
        }

        Context 'When passing no parameters' {
            It 'Should return an empty array' {
                $result = Get-SqlDscTraceFlag

                $result | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing specific server name' {
            It 'Should return an empty array' {
                $result = Get-SqlDscTraceFlag -ServerName 'localhost'

                $result | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $ServerName -eq 'localhost'
                } -Scope It -Times 1
            }
        }

        Context 'When passing specific instance name' {
            It 'Should return an empty array' {
                $result = Get-SqlDscTraceFlag -InstanceName 'SQL2022'

                $result | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $InstanceName -eq 'SQL2022'
                } -Scope It -Times 1
            }
        }

        Context 'When passing a service object' {
            It 'Should return an empty array' {
                $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.StartupParameters = $mockStartupParameters
                $mockServiceObject.Type = 'SqlServer'

                $result = Get-SqlDscTraceFlag -ServiceObject $mockServiceObject

                $result | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When one trace flag exist' {
        BeforeAll {
            Mock -CommandName Get-SqlDscStartupParameter -MockWith {
                return @{
                    TraceFlag = @(4199)
                }
            }
        }

        Context 'When passing no parameters' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag

                $result | Should-BeCollection -Count 1
                $result | Should-ContainCollection 4199

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing specific server name' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag -ServerName 'localhost'

                $result | Should-BeCollection -Count 1
                $result | Should-ContainCollection 4199

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $ServerName -eq 'localhost'
                } -Scope It -Times 1
            }
        }

        Context 'When passing specific instance name' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag -InstanceName 'SQL2022'

                $result | Should-BeCollection -Count 1
                $result | Should-ContainCollection 4199

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $InstanceName -eq 'SQL2022'
                } -Scope It -Times 1
            }
        }

        Context 'When passing a service object' {
            It 'Should return the correct values' {
                $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199'

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.StartupParameters = $mockStartupParameters
                $mockServiceObject.Type = 'SqlServer'

                $result = Get-SqlDscTraceFlag -ServiceObject $mockServiceObject

                $result | Should-BeCollection -Count 1
                $result | Should-ContainCollection 4199

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When multiple trace flag exist' {
        BeforeAll {
            Mock -CommandName Get-SqlDscStartupParameter -MockWith {
                return @{
                    TraceFlag = @(4199, 3226)
                }
            }
        }

        Context 'When passing no parameters' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag

                $result | Should-BeCollection -Count 2
                $result | Should-ContainCollection 4199
                $result | Should-ContainCollection 3226

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing specific server name' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag -ServerName 'localhost'

                $result | Should-BeCollection -Count 2
                $result | Should-ContainCollection 4199
                $result | Should-ContainCollection 3226

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $ServerName -eq 'localhost'
                } -Scope It -Times 1
            }
        }

        Context 'When passing specific instance name' {
            It 'Should return the correct values' {
                $result = Get-SqlDscTraceFlag -InstanceName 'SQL2022'

                $result | Should-BeCollection -Count 2
                $result | Should-ContainCollection 4199
                $result | Should-ContainCollection 3226

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $InstanceName -eq 'SQL2022'
                } -Scope It -Times 1
            }
        }

        Context 'When passing a service object' {
            It 'Should return the correct values' {
                $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199;-T3226'

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.StartupParameters = $mockStartupParameters
                $mockServiceObject.Type = 'SqlServer'

                $result = Get-SqlDscTraceFlag -ServiceObject $mockServiceObject

                $result | Should-BeCollection -Count 2
                $result | Should-ContainCollection 4199
                $result | Should-ContainCollection 3226

                Should-Invoke -CommandName Get-SqlDscStartupParameter -Exactly -Scope It -Times 1
            }
        }
    }
}
