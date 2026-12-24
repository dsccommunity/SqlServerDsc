[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Script-scoped variables for tracking method calls
    $script:mockMethodDisableWasRun = 0
}

Describe 'Disable-SqlDscLogin' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockFirstServer, 'Sales')
            $mockThirdLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockThirdServer, 'Sales')

            foreach ($mockLogin in @($mockFirstLogin, $mockThirdLogin))
            {
                Add-Member -InputObject $mockLogin -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockLogin -MemberType ScriptMethod -Name Disable -Force -Value {
                    $this.MockWrites++
                }
            }

            Mock -CommandName Get-SqlDscLogin -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstLogin
                }

                return $mockThirdLogin
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Disable-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Times 3 -Scope It
            $mockFirstLogin.MockWrites | Should-Be 1
            $mockThirdLogin.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $null = {
                $mockServers | Disable-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscLogin -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstLogin.MockWrites | Should-Be 1
            $mockThirdLogin.MockWrites | Should-Be 0
        }
    }

    Context 'When Get-SqlDscLogin fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscLogin -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Disable-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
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
                $null = { Disable-SqlDscLogin -ServerObject $mockServerObject -Name 'NonExistent' -Force } |
                    Should-Throw -AllowNonTerminatingError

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
