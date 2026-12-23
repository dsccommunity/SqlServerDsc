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

        It 'Should report the error and test the second server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Test-SqlDscIsLoginEnabled -Name 'Sales'
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 2
            $result.Output[0] | Should-BeFalse
            $result.Output[1] | Should-BeTrue
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the missing login error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Test-SqlDscIsLoginEnabled -Name 'Sales' -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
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
            $result = Test-SqlDscIsLoginEnabled -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

    It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
        @{
            ExpectedParameterSetName = 'ServerObject'
            ExpectedParameters = '-ServerObject <Server> -Name <string> [-Refresh] [<CommonParameters>]'
        },
        @{
            ExpectedParameterSetName = 'LoginObject'
            ExpectedParameters = '-LoginObject <Login> [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $result.ParameterSetName | Should-Be $ExpectedParameterSetName
        $result.ParameterListAsString | Should-Be $ExpectedParameters
    }

    It 'Should have ServerObject parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').Parameters['ServerObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have Name parameter as mandatory in ServerObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').Parameters['Name']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have LoginObject parameter as mandatory in LoginObject parameter set' {
        $parameterInfo = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').Parameters['LoginObject']
        $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
    }

    It 'Should have ServerObject parameter accept pipeline input' {
        $parameterInfo = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').Parameters['ServerObject']
        ($parameterInfo.Attributes.ValueFromPipeline -or $parameterInfo.Attributes.ValueFromPipelineByPropertyName) | Should-BeTrue
    }

    It 'Should have LoginObject parameter accept pipeline input' {
        $parameterInfo = (Get-Command -Name 'Test-SqlDscIsLoginEnabled').Parameters['LoginObject']
        ($parameterInfo.Attributes.ValueFromPipeline -or $parameterInfo.Attributes.ValueFromPipelineByPropertyName) | Should-BeTrue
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
