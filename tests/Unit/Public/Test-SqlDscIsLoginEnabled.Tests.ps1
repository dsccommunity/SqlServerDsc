[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsLoginEnabled' -Tag 'Public' {
    Context 'When the named login is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerWithObject, 'Sales')
            $mockServerWithObject.Logins.Add('Sales', $mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Login_Get_Missing }) -f 'Sales'
        }

        It 'Should report the error and test the second server' {
            $mockResult = @($mockServers | Test-SqlDscIsLoginEnabled -Name 'Sales' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            ($mockResult[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $mockResult[0].Exception.Message | Should-Be $expectedMessage
            $mockResult[0].TargetObject | Should-Be 'Sales'
            $mockResult[1] | Should-BeFalse
            $mockResult[2] | Should-BeTrue
        }
    }

    Context 'When Get-SqlDscLogin fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscLogin -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $mockResult = @(Test-SqlDscIsLoginEnabled -ServerObject $mockServer -Name 'Sales' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Lookup failed'
            $mockResult[1] | Should-BeFalse
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Test-SqlDscIsLoginEnabled').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Test-SqlDscIsLoginEnabled'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Test-SqlDscIsLoginEnabled'
            MockParameterSetName   = 'LoginObject'
            MockExpectedParameters = '-LoginObject <Login> [<CommonParameters>]'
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
            MockCommandName                = 'Test-SqlDscIsLoginEnabled'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Test-SqlDscIsLoginEnabled'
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscIsLoginEnabled').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
    }

    Context 'When using parameter set ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'
        }

        Context 'When the login is enabled' {
            BeforeAll {
                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
                $mockLoginObject.IsDisabled = $false

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    return $mockLoginObject
                }
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsLoginEnabled -ServerObject $mockServerObject -Name 'TestLogin'

                $result | Should-BeTrue

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin'
                } -Scope It -Times 1
            }
        }

        Context 'When the login is disabled' {
            BeforeAll {
                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
                $mockLoginObject.IsDisabled = $true

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    return $mockLoginObject
                }
            }

            It 'Should return $false' {
                $result = Test-SqlDscIsLoginEnabled -ServerObject $mockServerObject -Name 'TestLogin'

                $result | Should-BeFalse

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin'
                } -Scope It -Times 1
            }
        }

        Context 'When using Refresh parameter' {
            BeforeAll {
                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
                $mockLoginObject.IsDisabled = $false

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    return $mockLoginObject
                }
            }

            It 'Should pass Refresh parameter to Get-SqlDscLogin' {
                $result = Test-SqlDscIsLoginEnabled -ServerObject $mockServerObject -Name 'TestLogin' -Refresh

                $result | Should-BeTrue

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin' -and $Refresh -eq $true
                } -Scope It -Times 1
            }
        }
    }

    Context 'When using parameter set LoginObject' {
        Context 'When the login is enabled' {
            BeforeAll {
                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
                $mockLoginObject.IsDisabled = $false
            }

            It 'Should return $true' {
                $result = Test-SqlDscIsLoginEnabled -LoginObject $mockLoginObject

                $result | Should-BeTrue
            }
        }

        Context 'When the login is disabled' {
            BeforeAll {
                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
                $mockLoginObject.IsDisabled = $true
            }

            It 'Should return $false' {
                $result = Test-SqlDscIsLoginEnabled -LoginObject $mockLoginObject

                $result | Should-BeFalse
            }
        }
    }
}
