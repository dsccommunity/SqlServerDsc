[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Script-scoped variables for tracking method calls
    $script:mockMethodDisableWasRun = 0
}

Describe 'Disable-SqlDscLogin' -Tag 'Public' {
    Context 'When Get-SqlDscLogin fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscLogin -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Disable-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Disable-SqlDscLogin').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Disable-SqlDscLogin'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Disable-SqlDscLogin'
            MockParameterSetName   = 'LoginObject'
            MockExpectedParameters = '-LoginObject <Login> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Disable-SqlDscLogin'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Disable-SqlDscLogin'
            MockParameterSetName           = 'LoginObject'
            MockExpectedPipelineParameters = @('LoginObject')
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
        $mockCmdletBinding = (Get-Command -Name 'Disable-SqlDscLogin').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When using parameter set ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
            $mockLoginObject.IsDisabled = $false

            Mock -CommandName Get-SqlDscLogin -MockWith {
                return @($mockLoginObject)
            }
        }

        Context 'When the login should be disabled' {
            BeforeAll {
                $script:mockMethodDisableWasRun = 0

                $mockLoginObject | Add-Member -MemberType 'ScriptMethod' -Name 'Disable' -Value {
                    $script:mockMethodDisableWasRun += 1
                } -Force

                # Add parent property
                $mockLoginObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
            }

            It 'Should call the correct methods' {
                Disable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -Force

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin'
                } -Scope It -Times 1

                $script:mockMethodDisableWasRun | Should-Be 1
            }

            It 'Should not call Disable method when using WhatIf' {
                $script:mockMethodDisableWasRun = 0

                Disable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -WhatIf

                $script:mockMethodDisableWasRun | Should-Be 0
            }
        }

        Context 'When the login does not exist' {
            BeforeAll {
                Mock -CommandName Get-SqlDscLogin -MockWith {
                    return @()
                }
            }

            It 'Should throw a terminating error when login is not found' {
                $null = { Disable-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistent' -Force } | Should-Throw

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'NonExistent'
                } -Scope It -Times 1
            }
        }

        Context 'When using Refresh parameter' {
            It 'Should pass Refresh parameter to Get-SqlDscLogin' {
                Disable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -Refresh -Force

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin' -and $Refresh -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When using parameter set LoginObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
            $mockLoginObject.IsDisabled = $false
            $mockLoginObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force

            $script:mockMethodDisableWasRun = 0
            $script:mockGetSqlDscLoginWasRun = 0

            $mockLoginObject | Add-Member -MemberType 'ScriptMethod' -Name 'Disable' -Value {
                $script:mockMethodDisableWasRun += 1
            } -Force

            Mock -CommandName Get-SqlDscLogin -MockWith {
                return @($mockLoginObject)
            }
        }

        It 'Should call the correct methods and not invoke Get-SqlDscLogin' {
            $script:mockMethodDisableWasRun = 0

            Disable-SqlDscLogin -LoginObject $mockLoginObject -Force

            $script:mockMethodDisableWasRun | Should-Be 1
            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Scope It -Times 0
        }

        It 'Should not call Disable method when using WhatIf' {
            $script:mockMethodDisableWasRun = 0

            Disable-SqlDscLogin -LoginObject $mockLoginObject -WhatIf

            $script:mockMethodDisableWasRun | Should-Be 0
        }
    }
}
