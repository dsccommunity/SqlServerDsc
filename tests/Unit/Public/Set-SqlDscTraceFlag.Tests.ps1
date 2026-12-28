[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscTraceFlag' -Tag 'Public' {
    Context 'When Set-SqlDscStartupParameter fails' {
        BeforeAll {
            Mock -CommandName Set-SqlDscStartupParameter -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscTraceFlag -TraceFlag 4199 -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Set-SqlDscTraceFlag').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> -TraceFlag <uint[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscTraceFlag'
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
            MockCommandName        = 'Set-SqlDscTraceFlag'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> -TraceFlag <uint32[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscTraceFlag'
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
        (Get-Command -Name 'Set-SqlDscTraceFlag').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Set-SqlDscTraceFlag'
            MockParameterSetName           = 'ByServiceObject'
            MockExpectedPipelineParameters = @('ServiceObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscTraceFlag'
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscTraceFlag').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            $null = { Set-SqlDscTraceFlag -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When setting a trace flag by a service object' {
        BeforeAll {
            Mock -CommandName Set-SqlDscStartupParameter

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$SQL2022'
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Confirm:$false -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -Force -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should not call the mocked method and should not have changed the value in the object' {
                $null = Set-SqlDscTraceFlag -ServiceObject $mockServiceObject -TraceFlag 4199 -WhatIf -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -Scope It -Times 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = $mockServiceObject | Set-SqlDscTraceFlag -TraceFlag 4199 -Force -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }
        }
    }

    Context 'When setting a trace flag by default parameter set and parameters default values' {
        BeforeAll {
            Mock -CommandName Set-SqlDscStartupParameter
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscTraceFlag -TraceFlag 4199 -Confirm:$false -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscTraceFlag -TraceFlag 4199 -Force -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                    $TraceFlag -contains 4199
                } -Scope It -Times 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should not call the mocked method and should not have changed the value in the object' {
                $null = Set-SqlDscTraceFlag -TraceFlag 4199 -WhatIf -ErrorAction 'Stop'

                Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When clearing all trace flags' {
        BeforeAll {
            Mock -CommandName Set-SqlDscStartupParameter
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Set-SqlDscTraceFlag -TraceFlag @() -Force -ErrorAction 'Stop'

            Should-Invoke -CommandName Set-SqlDscStartupParameter -Exactly -ParameterFilter {
                $TraceFlag.Count -eq 0
            } -Scope It -Times 1
        }
    }
}
