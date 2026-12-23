[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Script-scoped variables for tracking method calls
    $script:mockMethodDisableWasRun = 0
}

Describe 'Disable-SqlDscLogin' -Tag 'Public' {
    Context 'When the named login is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerWithObject, 'Sales')
            $mockServerWithObject.Logins.Add('Sales', $mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Login_Get_Missing }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Disable-SqlDscLogin -Name 'Sales' -Force
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.IsDisabled | Should-BeFalse
            $mockServerWithObject.MockLoginDisableCallCount | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing login error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Disable-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.IsDisabled | Should-BeFalse
            $mockServerWithObject.MockLoginDisableCallCount | Should-Be 0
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
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
        @{
            ExpectedParameterSetName = 'ServerObject'
            ExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        },
        @{
            ExpectedParameterSetName = 'LoginObject'
            ExpectedParameters = '-LoginObject <Login> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Disable-SqlDscLogin').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $result.ParameterSetName | Should-Be $ExpectedParameterSetName
        $result.ParameterListAsString | Should-Be $ExpectedParameters
    }

    It 'Should have ServerObject parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Disable-SqlDscLogin').Parameters['ServerObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have Name parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Disable-SqlDscLogin').Parameters['Name']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have LoginObject parameter as mandatory in LoginObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Disable-SqlDscLogin').Parameters['LoginObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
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
