[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Script-scoped variables for tracking method calls
    $script:mockMethodEnableWasRun = 0
}

Describe 'Enable-SqlDscLogin' -Tag 'Public' {
    Context 'When the named login is missing on the first server' {
        BeforeAll {
            $mockServerWithoutLogin = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithLogin = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerWithLogin, 'Sales')
            $mockLogin.IsDisabled = $true
            $mockServerWithLogin.Logins.Add('Sales', $mockLogin)
            $mockServers = @($mockServerWithoutLogin, $mockServerWithLogin)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Login_Get_Missing }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscLogin -Name 'Sales' -Force
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'GSDL0001,Enable-SqlDscLogin'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockLogin.IsDisabled | Should-BeTrue
        }

        It 'Should let a guarded caller catch the missing login error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Stop'
            }

            $result.Error.FullyQualifiedErrorId | Should-Be 'GSDL0001,Enable-SqlDscLogin'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockLogin.IsDisabled | Should-BeTrue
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
            $null = { Enable-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -Force } |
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
        $result = (Get-Command -Name 'Enable-SqlDscLogin').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $result.ParameterSetName | Should-Be $ExpectedParameterSetName
        $result.ParameterListAsString | Should-Be $ExpectedParameters
    }

    It 'Should have ServerObject parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Enable-SqlDscLogin').Parameters['ServerObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have Name parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Enable-SqlDscLogin').Parameters['Name']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have LoginObject parameter as mandatory in LoginObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Enable-SqlDscLogin').Parameters['LoginObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    Context 'When using parameter set ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('TestLogin')
            $mockLoginObject.IsDisabled = $true

            Mock -CommandName Get-SqlDscLogin -MockWith {
                return @($mockLoginObject)
            }
        }

        Context 'When the login should be enabled' {
            BeforeAll {
                $script:mockMethodEnableWasRun = 0

                $mockLoginObject | Add-Member -MemberType 'ScriptMethod' -Name 'Enable' -Value {
                    $script:mockMethodEnableWasRun += 1
                } -Force

                # Add parent property
                $mockLoginObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force
            }

            It 'Should call the correct methods' {
                Enable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -Force

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -ParameterFilter {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'TestLogin'
                } -Scope It -Times 1

                $script:mockMethodEnableWasRun | Should-Be 1
            }

            It 'Should not call Enable method when using WhatIf' {
                $script:mockMethodEnableWasRun = 0

                Enable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -WhatIf

                $script:mockMethodEnableWasRun | Should-Be 0
            }
        }

        Context 'When using Refresh parameter' {
            It 'Should pass Refresh parameter to Get-SqlDscLogin' {
                Enable-SqlDscLogin -ServerObject $mockServerObject -Name 'TestLogin' -Refresh -Force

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
            $mockLoginObject.IsDisabled = $true
            $mockLoginObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force

            $script:mockMethodEnableWasRun = 0
            $script:mockGetSqlDscLoginWasRun = 0

            $mockLoginObject | Add-Member -MemberType 'ScriptMethod' -Name 'Enable' -Value {
                $script:mockMethodEnableWasRun += 1
            } -Force

            Mock -CommandName Get-SqlDscLogin -MockWith {
                return @($mockLoginObject)
            }
        }

        It 'Should call the correct methods and not invoke Get-SqlDscLogin' {
            $script:mockMethodEnableWasRun = 0

            Enable-SqlDscLogin -LoginObject $mockLoginObject -Force

            $script:mockMethodEnableWasRun | Should-Be 1
            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Scope It -Times 0
        }

        It 'Should not call Enable method when using WhatIf' {
            $script:mockMethodEnableWasRun = 0

            Enable-SqlDscLogin -LoginObject $mockLoginObject -WhatIf

            $script:mockMethodEnableWasRun | Should-Be 0
        }
    }
}
