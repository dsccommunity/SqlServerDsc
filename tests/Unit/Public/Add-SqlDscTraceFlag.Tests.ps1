[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Add-SqlDscTraceFlag' -Tag 'Public' {

    BeforeAll {
        $mockFailedService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
        $mockFailedService.Name = 'MSSQL$FAILED'
        $mockHealthyService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
        $mockHealthyService.Name = 'MSSQL$HEALTHY'
        $mockServices = @($mockFailedService, $mockHealthyService)
        $traceFlagParameters = @{
            TraceFlag = 1117
            Force = $true
        }
    }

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
            $null = { Add-SqlDscTraceFlag -TraceFlag 1117 -Force } |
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
            $null = { Add-SqlDscTraceFlag -TraceFlag 1117 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Set-SqlDscTraceFlag
        }
    }

    BeforeDiscovery {
        $mockTraceFlagFailures = @(
            @{
                MockOperation = 'read'
                MockFailingCommand = 'Get-SqlDscTraceFlag'
                MockErrorId = 'TraceFlagReadFailed'
            }
            @{
                MockOperation = 'write'
                MockFailingCommand = 'Set-SqlDscStartupParameter'
                MockErrorId = 'TraceFlagWriteFailed'
            }
        )
    }

    Context 'When a trace flag <MockOperation> fails for a service' -ForEach $mockTraceFlagFailures {
        BeforeAll {
            $mockErrorMessage = "Trace flag $MockOperation failed."
            $mockErrorRecord = [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new($mockErrorMessage),
                $mockErrorId,
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                $mockFailedService
            )

            Mock -CommandName Get-SqlDscTraceFlag -MockWith { return @(4199, 3226) }
            Mock -CommandName Set-SqlDscStartupParameter
            Mock -CommandName $MockFailingCommand -ParameterFilter {
                $ServiceObject.Name -eq $mockFailedService.Name
            } -MockWith { throw $mockErrorRecord }
        }

        It 'Should report the <MockOperation> error once and update the next service by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServices | Add-SqlDscTraceFlag @traceFlagParameters
            }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be "$mockErrorId,Add-SqlDscTraceFlag"
            $result.Errors[0].Exception.Message | Should-Be $mockErrorMessage
            $result.Errors[0].CategoryInfo.Category | Should-Be 'InvalidOperation'
            $result.Errors[0].TargetObject | Should-Be $mockFailedService
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName $MockFailingCommand -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceObject.Name -eq $mockFailedService.Name
            }

            if ($MockOperation -eq 'read')
            {
                Should-NotInvoke -CommandName Set-SqlDscStartupParameter -ParameterFilter {
                    $ServiceObject.Name -eq $mockFailedService.Name
                }
            }

            Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceObject.Name -eq $mockHealthyService.Name -and ($TraceFlag -join ',') -eq '1117,3226,4199'
            }
        }

        It 'Should stop at the <MockOperation> error with ErrorAction Stop' {
            $caughtError = $null
            $output = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                $mockServices | Add-SqlDscTraceFlag @traceFlagParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
                $callerContinued = $true
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $output.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be "$mockErrorId,Add-SqlDscTraceFlag"
            $caughtError.Exception.Message | Should-Be $mockErrorMessage
            $caughtError.TargetObject | Should-Be $mockFailedService
            $callerContinued | Should-BeFalse
            Should-Invoke -CommandName $MockFailingCommand -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceObject.Name -eq $mockFailedService.Name
            }

            if ($MockOperation -eq 'read')
            {
                Should-NotInvoke -CommandName Set-SqlDscStartupParameter -ParameterFilter {
                    $ServiceObject.Name -eq $mockFailedService.Name
                }
            }

            Should-NotInvoke -CommandName Get-SqlDscTraceFlag -ParameterFilter {
                $ServiceObject.Name -eq $mockHealthyService.Name
            }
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
        $result = (Get-Command -Name 'Add-SqlDscTraceFlag').ParameterSets |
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
                    Expression = { Format-TestParameterSet -ParameterSet $_ }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            $null = { Add-SqlDscTraceFlag -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing $null in TraceFlag array' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot validate argument on parameter ''TraceFlag''*'

            $null = { Add-SqlDscTraceFlag -TraceFlag @(4199, $null, 3226) -Force } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When there are no existing trace flags' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @()
            }
        }

        Context 'When adding a trace flag by a service object' {
            BeforeAll {
                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Confirm:$false -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag -contains 4199
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Force -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag -contains 4199
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should not call the mocked method and should not have changed the value in the object' {
                    $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -WhatIf -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
                }
            }

            Context 'When passing parameter ServerObject over the pipeline' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = $mockServiceObject | Add-SqlDscTraceFlag -TraceFlag 4199 -Force -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag -contains 4199
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When adding a trace flag by default parameter set and parameters default values' {
            Context 'When using parameter Confirm with value $false' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Add-SqlDscTraceFlag -TraceFlag 4199 -Confirm:$false -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag -contains 4199
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter Force' {
                It 'Should call the mocked method and have correct value in the object' {
                    $null = Add-SqlDscTraceFlag -TraceFlag 4199 -Force -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                        $TraceFlag -contains 4199
                    } -Scope It -Times 1
                }
            }

            Context 'When using parameter WhatIf' {
                It 'Should not call the mocked method and should not have changed the value in the object' {
                    $null = Add-SqlDscTraceFlag -TraceFlag 4199 -WhatIf -ErrorAction 'Stop'

                    Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
                }
            }
        }
    }

    Context 'When there are an existing trace flag' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
            Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                return @(3226)
            }

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$SQL2022'
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Force -ErrorAction 'Stop'

            Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                $TraceFlag.Count -eq 2 -and
                $TraceFlag -contains 4199 -and
                $TraceFlag -contains 3226
            } -Scope It -Times 1
        }

        It 'Should not add duplicate if it already exist' {
            $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 3226 -Force -ErrorAction 'Stop'

            # Should not call Set-SqlDscTraceFlag when the trace flag already exists (idempotent)
            Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
        }
    }

    Context 'When duplicate trace flags are provided in the input' {
        BeforeAll {
            Mock -CommandName Set-SqlDscTraceFlag
        }

        Context 'When there are no existing trace flags and duplicates are provided' {
            BeforeAll {
                Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                    return @()
                }

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            It 'Should de-duplicate trace flags when only duplicates are provided' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,4199 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 1 -and
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }

            It 'Should de-duplicate trace flags when mix of unique and duplicates are provided' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,3226,4199,3226 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 2 -and
                    $TraceFlag -contains 4199 -and
                    $TraceFlag -contains 3226
                } -Scope It -Times 1
            }

            It 'Should handle multiple duplicates of multiple trace flags' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,4199,3226,3226,3226,1222 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 3 -and
                    $TraceFlag -contains 4199 -and
                    $TraceFlag -contains 3226 -and
                    $TraceFlag -contains 1222
                } -Scope It -Times 1
            }
        }

        Context 'When there are existing trace flags and duplicates are provided' {
            BeforeAll {
                Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                    return @(3226)
                }

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            It 'Should de-duplicate when adding trace flags that include duplicates and existing flag' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,3226,4199 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 2 -and
                    $TraceFlag -contains 4199 -and
                    $TraceFlag -contains 3226
                } -Scope It -Times 1
            }

            It 'Should de-duplicate when all provided trace flags are duplicates of existing flag' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 3226,3226 -Force

                # Should not call Set-SqlDscTraceFlag when all flags already exist (idempotent)
                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -Scope It -Times 0
            }

            It 'Should de-duplicate complex scenario with existing and new flags' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,4199,3226,1222,1222 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 3 -and
                    $TraceFlag -contains 4199 -and
                    $TraceFlag -contains 3226 -and
                    $TraceFlag -contains 1222
                } -Scope It -Times 1
            }
        }

        Context 'When there are multiple existing trace flags and duplicates are provided' {
            BeforeAll {
                Mock -CommandName Get-SqlDscTraceFlag -MockWith {
                    return @(3226, 1222)
                }

                $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockServiceObject.Name = 'MSSQL$SQL2022'
            }

            It 'Should de-duplicate and merge with multiple existing trace flags' {
                $null = Add-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199,4199,3226,1222 -Force

                Should-Invoke -CommandName Set-SqlDscTraceFlag -Exactly -ParameterFilter {
                    $TraceFlag.Count -eq 3 -and
                    $TraceFlag -contains 4199 -and
                    $TraceFlag -contains 3226 -and
                    $TraceFlag -contains 1222
                } -Scope It -Times 1
            }
        }
    }
}
