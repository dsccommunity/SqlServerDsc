[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscLogin' -Tag 'Public' {
    Context 'When the principal collection is unavailable' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Logins = $null
        }

        It 'Should propagate the lookup error' {
            $null = { Get-SqlDscLogin -ServerObject $mockServer -Name 'Sales' } |
                Should-Throw -FullyQualifiedErrorId 'NullArray,Get-SqlDscLogin'
        }
    }

    Context 'When the Logins collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Sales')
            $mockHealthyLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockHealthyServer, 'Sales')
            $mockServer.Logins['Sales'] = $mockCachedLogin
            $mockHealthyServer.Logins['Sales'] = $mockHealthyLogin

            Add-Member -InputObject $mockServer.Logins -MemberType ScriptMethod -Name Refresh -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            Add-Member -InputObject $mockHealthyServer.Logins -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            $mockServers = @($mockServer, $mockHealthyServer)
        }

        It 'Should report the failure and only return the login from the next server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Get-SqlDscLogin -Name 'Sales' -Refresh
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockHealthyLogin
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the refresh failure before any output' {
            $refreshError = $null
            $loginOutput = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                $mockServers | Get-SqlDscLogin -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $loginOutput.Add($_) }
                $callerContinued = $true
            }
            catch [System.Management.Automation.MethodInvocationException]
            {
                $refreshError = $_
            }

            $refreshError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $loginOutput.Count | Should-Be 0
            $callerContinued | Should-BeFalse
        }

        It 'Should return the cached login on an ordinary read' {
            $result = Get-SqlDscLogin -ServerObject $mockServer -Name 'Sales'

            $result | Should-BeSame $mockCachedLogin
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <string>] [-Refresh] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Get-SqlDscLogin').ParameterSets |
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
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have the correct parameter metadata for ServerObject, Name, and Refresh' {
        $cmd = Get-Command -Name 'Get-SqlDscLogin'

        # Test ServerObject parameter
        $cmd.Parameters['ServerObject'].ParameterType.FullName | Should-Be 'Microsoft.SqlServer.Management.Smo.Server'
        $cmd.Parameters['ServerObject'].Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        $cmd.Parameters['ServerObject'].Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }

        # Test Name parameter
        $cmd.Parameters['Name'].ParameterType.FullName | Should-Be 'System.String'
        $cmd.Parameters['Name'].Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }

        # Test Refresh parameter
        $cmd.Parameters['Refresh'].ParameterType.FullName | Should-Be 'System.Management.Automation.SwitchParameter'
        $cmd.Parameters['Refresh'].Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
    }

    Context 'When no login exists' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return @{}
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'TestLogin'
            }
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Login_Get_Missing
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscLogin @mockDefaultParameters -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'TestLogin')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscLogin @mockDefaultParameters -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When getting a specific login' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockServerObject = $mockServerObject |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return @{
                        'TestLogin' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                            $mockServerObject,
                            'TestLogin'
                        )
                    }
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'TestLogin'
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscLogin @mockDefaultParameters

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
            $result.Name | Should-Be 'TestLogin'
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should return the correct values' {
                $result = $mockServerObject | Get-SqlDscLogin -Name 'TestLogin'

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
                $result.Name | Should-Be 'TestLogin'
            }
        }
    }

    Context 'When getting all current logins' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockServerObject = $mockServerObject |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return @(
                        (
                            New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                                $mockServerObject,
                                'TestLogin1'
                            )
                        ),
                        (
                            New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                                $mockServerObject,
                                'TestLogin2'
                            )
                        )
                    )
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscLogin @mockDefaultParameters

            # TODO: See if this still fails if remove
            #Should-HaveType -Actual $result -Expected ([Microsoft.SqlServer.Management.Smo.Login])
            $result | Should-BeCollection -Count 2
            $result.Name | Should-ContainCollection 'TestLogin1'
            $result.Name | Should-ContainCollection 'TestLogin2'
        }
    }

    Context 'When using the Refresh parameter' {
        BeforeAll {
            $script:mockRefreshCallCount = 0

            $mockLoginsCollection = @{
                'TestLogin' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                    $null,
                    'TestLogin'
                )
            } |
                Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:mockRefreshCallCount++
                } -PassThru -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockServerObject = $mockServerObject |
                Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                    return $mockLoginsCollection
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'TestLogin'
                Refresh = $true
            }
        }

        It 'Should call the Refresh method on the Logins collection' {
            Get-SqlDscLogin @mockDefaultParameters

            $script:mockRefreshCallCount | Should-Be 1
        }
    }
}
