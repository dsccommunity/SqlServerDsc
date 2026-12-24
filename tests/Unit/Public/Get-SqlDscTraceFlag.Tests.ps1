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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Get-SqlDscTraceFlag').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [<CommonParameters>]'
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

    It 'Should use ByServerName as the default parameter set' {
        (Get-Command -Name 'Get-SqlDscTraceFlag').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscTraceFlag').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.UInt32[]') -IgnoreOrder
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
