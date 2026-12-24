[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Add-SqlDscTraceFlag' -Tag 'Public' {

    BeforeAll {
        $mockFirstService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
        $mockFirstService.Name = 'MSSQL$FIRST'
        $mockFailedService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
        $mockFailedService.Name = 'MSSQL$FAILED'
        $mockHealthyService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
        $mockHealthyService.Name = 'MSSQL$HEALTHY'
        $mockServices = @($mockFirstService, $mockFailedService, $mockHealthyService)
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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'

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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'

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

        It 'Should report the <MockOperation> error once and update the next service' {
            $mockResult = @($mockServices | Add-SqlDscTraceFlag @traceFlagParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be "$mockErrorId,Add-SqlDscTraceFlag"
            $mockResult[0].Exception.Message | Should-Be $mockErrorMessage
            $mockResult[0].CategoryInfo.Category | Should-Be 'InvalidOperation'
            $mockResult[0].TargetObject | Should-Be $mockFailedService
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
                $ServiceObject.Name -eq $mockFirstService.Name -and ($TraceFlag -join ',') -eq '1117,3226,4199'
            }

            Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceObject.Name -eq $mockHealthyService.Name -and ($TraceFlag -join ',') -eq '1117,3226,4199'
            }
        }

        It 'Should stop at the <MockOperation> error with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServices | Add-SqlDscTraceFlag @traceFlagParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockOutput.Count | Should-Be 0
            $mockError.FullyQualifiedErrorId | Should-Be "$mockErrorId,Add-SqlDscTraceFlag"
            $mockError.Exception.Message | Should-Be $mockErrorMessage
            $mockError.TargetObject | Should-Be $mockFailedService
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
                $ServiceObject.Name -eq $mockFirstService.Name -and ($TraceFlag -join ',') -eq '1117,3226,4199'
            }

            Should-NotInvoke -CommandName Get-SqlDscTraceFlag -ParameterFilter {
                $ServiceObject.Name -eq $mockHealthyService.Name
            }
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Add-SqlDscTraceFlag').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Add-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> -TraceFlag <uint[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Add-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '-TraceFlag <uint[]> [-ServerName <string>] [-InstanceName <string>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Add-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> -TraceFlag <uint32[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Add-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '-TraceFlag <uint32[]> [-ServerName <string>] [-InstanceName <string>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
        (Get-Command -Name 'Add-SqlDscTraceFlag').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Add-SqlDscTraceFlag'
            MockParameterSetName           = 'ByServiceObject'
            MockExpectedPipelineParameters = @('ServiceObject')
        }
        @{
            MockCommandName                = 'Add-SqlDscTraceFlag'
            MockParameterSetName           = 'ByServerName'
            MockExpectedPipelineParameters = @()
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockPipelineParameters = @(
            $mockParameterSet.Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Add-SqlDscTraceFlag').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Add-SqlDscTraceFlag'
            MockParameterName = 'TraceFlag'
            MockMinimum       = 1.0
            MockMaximum       = 4294967295.0
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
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
