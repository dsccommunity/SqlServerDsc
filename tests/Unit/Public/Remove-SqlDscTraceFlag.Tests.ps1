[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscTraceFlag' -Tag 'Public' {
    Context 'When Remove-CommonParameter fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(4199, 3226)
            }
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Remove-CommonParameter -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscTraceFlag -TraceFlag 4199 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Set-SqlDscTraceFlag
        }
    }

    Context 'When Get-SqlDscTraceFlag fails' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscTraceFlag -TraceFlag 4199 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Set-SqlDscTraceFlag
        }
    }

    Context 'When Compare-Object fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(4199, 3226)
            }
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Compare-Object -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscTraceFlag -TraceFlag 4199 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Set-SqlDscTraceFlag
        }
    }

    Context 'When Set-SqlDscTraceFlag fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(4199, 3226)
            }
            Mock -CommandName Set-SqlDscTraceFlag -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Remove-SqlDscTraceFlag -TraceFlag 4199 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> -TraceFlag <uint[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'ByServerName'
            MockExpectedParameters = '-TraceFlag <uint[]> [-ServerName <string>] [-InstanceName <string>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Remove-SqlDscTraceFlag').ParameterSets |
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

            $null = { Remove-SqlDscTraceFlag -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When there are an existing trace flag' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(4199)
            }
        }

        Context 'When removing a trace flag by a service object' {
            BeforeAll {
                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Confirm:$false

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag.Count -eq 0
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Force

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag.Count -eq 0
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should not call the mocked method and should not have changed the value in the object' {
                    $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -WhatIf

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
                }
            }

            Context 'When passing parameter ServerObject over the pipeline' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = $mockServiceObject | Remove-SqlDscTraceFlag -TraceFlag 4199 -Force

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag.Count -eq 0
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When removing a trace flag by default parameter set and parameters default values' {
            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Remove-SqlDscTraceFlag -TraceFlag 4199 -Confirm:$false

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag.Count -eq 0
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Remove-SqlDscTraceFlag -TraceFlag 4199 -Force

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag.Count -eq 0
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should not call the mocked method and should not have changed the value in the object' {
                    $null = Remove-SqlDscTraceFlag -TraceFlag 4199 -WhatIf

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
                }
            }
        }

        Context 'When the trace flag to remove does not exist' {
            BeforeAll {
                Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                    return @(4199)
                }

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            It 'Should not call Set-SqlDscTraceFlag when there is no effective change' {
                $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 3226 -Force

                # Should not call Set since the trace flag to remove doesn't exist (no effective change).
                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When there are no existing trace flags' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @()
            }

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$SQL2022'
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Force

            Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
        }
    }

    Context 'When there are trace flags left after the removal' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(4199, 3226)
            }

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$SQL2022'
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Remove-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 3226 -Force

            # Should still re-set the existing trace flag.
            Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                $TraceFlag -contains 4199
            } -Scope It -Times 1
        }
    }
}
