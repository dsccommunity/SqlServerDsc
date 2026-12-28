[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSDatabaseTimeout' {
    Context 'When validating parameter sets' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'Set-SqlDscRSDatabaseTimeout').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName   = 'LogonTimeout'
                MockExpectedParameters = '-Configuration <Object> -LogonTimeout <int> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName   = 'QueryTimeout'
                MockExpectedParameters = '-Configuration <Object> -QueryTimeout <int> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName   = 'BothTimeouts'
                MockExpectedParameters = '-Configuration <Object> -LogonTimeout <int> -QueryTimeout <int> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use LogonTimeout as the default parameter set' {
            (Get-Command -Name 'Set-SqlDscRSDatabaseTimeout').DefaultParameterSet | Should-Be 'LogonTimeout'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName           = 'LogonTimeout'
                MockExpectedPipelineParameters = @('Configuration')
            }
            @{
                MockCommandName                = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName           = 'QueryTimeout'
                MockExpectedPipelineParameters = @('Configuration')
            }
            @{
                MockCommandName                = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterSetName           = 'BothTimeouts'
                MockExpectedPipelineParameters = @('Configuration')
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscRSDatabaseTimeout').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterName = 'LogonTimeout'
                MockMinimum       = 0
                MockMaximum       = 2147483647
            }
            @{
                MockCommandName   = 'Set-SqlDscRSDatabaseTimeout'
                MockParameterName = 'QueryTimeout'
                MockMinimum       = 0
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscRSDatabaseTimeout').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
        }
    }

    Context 'When setting LogonTimeout only' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should call SetDatabaseLogonTimeout method' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseLogonTimeout' -and
                $Arguments.LogonTimeout -eq 30
            } -Scope It -Times 1
        }

        It 'Should not call SetDatabaseQueryTimeout method' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseQueryTimeout'
            } -Scope It -Times 0
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting QueryTimeout only' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should call SetDatabaseQueryTimeout method' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseQueryTimeout' -and
                $Arguments.QueryTimeout -eq 120
            } -Scope It -Times 1
        }

        It 'Should not call SetDatabaseLogonTimeout method' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseLogonTimeout'
            } -Scope It -Times 0
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting both LogonTimeout and QueryTimeout' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should call both SetDatabaseLogonTimeout and SetDatabaseQueryTimeout methods' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -QueryTimeout 120 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseLogonTimeout' -and
                $Arguments.LogonTimeout -eq 30
            } -Scope It -Times 1

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseQueryTimeout' -and
                $Arguments.QueryTimeout -eq 120
            } -Scope It -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -QueryTimeout 120 -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting timeout to 0 (no timeout)' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should accept LogonTimeout value of 0' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 0 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseLogonTimeout' -and
                $Arguments.LogonTimeout -eq 0
            } -Scope It -Times 1
        }

        It 'Should accept QueryTimeout value of 0' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 0 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseQueryTimeout' -and
                $Arguments.QueryTimeout -eq 0
            } -Scope It -Times 1
        }
    }

    Context 'When using PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance when setting LogonTimeout' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }

        It 'Should return the configuration CIM instance when setting QueryTimeout' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }

        It 'Should return the configuration CIM instance when setting both timeouts' {
            $result = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -QueryTimeout 120 -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set LogonTimeout without confirmation' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 1
        }

        It 'Should set QueryTimeout without confirmation' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 1
        }

        It 'Should set both timeouts without confirmation' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -QueryTimeout 120 -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 2
        }
    }

    Context 'When SetDatabaseLogonTimeout method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetDatabaseLogonTimeout() failed with an error.'
            }
        }

        It 'Should throw a terminating error with correct error ID' {
            $null = { $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSRSDT0001,Set-SqlDscRSDatabaseTimeout'
        }
    }

    Context 'When SetDatabaseQueryTimeout method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetDatabaseQueryTimeout() failed with an error.'
            }
        }

        It 'Should throw a terminating error with correct error ID' {
            $null = { $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSRSDT0002,Set-SqlDscRSDatabaseTimeout'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod when setting LogonTimeout' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 0
        }

        It 'Should not call Invoke-RsCimMethod when setting QueryTimeout' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -QueryTimeout 120 -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 0
        }

        It 'Should not call Invoke-RsCimMethod when setting both timeouts' {
            $null = $mockCimInstance | Set-SqlDscRSDatabaseTimeout -LogonTimeout 30 -QueryTimeout 120 -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Scope It -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set LogonTimeout using Configuration parameter' {
            $null = Set-SqlDscRSDatabaseTimeout -Configuration $mockCimInstance -LogonTimeout 30 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseLogonTimeout'
            } -Scope It -Times 1
        }

        It 'Should set QueryTimeout using Configuration parameter' {
            $null = Set-SqlDscRSDatabaseTimeout -Configuration $mockCimInstance -QueryTimeout 120 -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetDatabaseQueryTimeout'
            } -Scope It -Times 1
        }
    }
}
