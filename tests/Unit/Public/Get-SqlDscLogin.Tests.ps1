[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscLogin' -Tag 'Public' {
    Context 'When the Logins collection cannot be read' {
        It 'Should stop and preserve the collection error' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.MockLoginsException = [System.InvalidOperationException]::new('Collection read failed')

            $mockError = { Get-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockServer.MockLoginsException
        }
    }

    Context 'When the Logins collection cannot look up a name' {
        It 'Should stop and preserve the lookup error' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockLookupException = [System.InvalidOperationException]::new('Named lookup failed')
            $mockLookupMethod = { throw $mockLookupException }.GetNewClosure()
            Add-Member -InputObject $mockServer.Logins -MemberType ScriptMethod -Name get_Item -Value $mockLookupMethod -Force

            $mockError = { Get-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockLookupException
        }
    }

    Context 'When a pipeline contains servers with different collations' {
        It 'Should match the name only on the case-insensitive server' {
            $mockSensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockInsensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSensitiveServer.Logins = [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal)
            $mockInsensitiveServer.Logins = [System.Collections.Hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
            $mockSensitiveServer.Logins['Sales'] = [Microsoft.SqlServer.Management.Smo.Login]::new($mockSensitiveServer, 'Sales')
            $mockExpectedPrincipal = [Microsoft.SqlServer.Management.Smo.Login]::new($mockInsensitiveServer, 'Sales')
            $mockInsensitiveServer.Logins['Sales'] = $mockExpectedPrincipal

            $mockResult = @(
                @($mockSensitiveServer, $mockInsensitiveServer) |
                    Get-SqlDscLogin -Name 'sales' -ErrorAction 'SilentlyContinue' -ErrorVariable mockLookupErrors
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockExpectedPrincipal
            $mockLookupErrors.Count | Should-Be 1
            $mockLookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDL0001,Get-SqlDscLogin'
        }
    }

    Context 'When the Logins collection cannot refresh' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServer, 'Sales')
            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockFirstServer, 'Sales')
            $mockHealthyLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockHealthyServer, 'Sales')
            $mockServer.Logins['Sales'] = $mockCachedLogin
            $mockFirstServer.Logins['Sales'] = $mockFirstLogin
            $mockHealthyServer.Logins['Sales'] = $mockHealthyLogin

            Add-Member -InputObject $mockServer.Logins -MemberType ScriptMethod -Name Refresh -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            Add-Member -InputObject $mockFirstServer.Logins -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            Add-Member -InputObject $mockHealthyServer.Logins -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            $mockServers = @($mockFirstServer, $mockServer, $mockHealthyServer)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Get-SqlDscLogin -Name 'Sales' -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstLogin
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockHealthyLogin
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Get-SqlDscLogin -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstLogin
        }

        It 'Should return the cached login on an ordinary read' {
            $result = Get-SqlDscLogin -ServerObject $mockServer -Name 'Sales'

            $result | Should-BeSame $mockCachedLogin
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscLogin').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscLogin'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <string>] [-Refresh] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscLogin'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('ServerObject')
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
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscLogin').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Login[]')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    It 'Should use the SMO Server type for ServerObject' {
        $mockServerParameter = (Get-Command -Name 'Get-SqlDscLogin').Parameters['ServerObject']

        $mockServerParameter.ParameterType.FullName | Should-Be 'Microsoft.SqlServer.Management.Smo.Server'
    }

    Context 'When the named login is missing' {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name         = 'TestLogin'
            }
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Login_Get_Missing
            }
        }

        It 'Should emit zero objects and report the missing login with ErrorAction SilentlyContinue' {
            $result = @(
                Get-SqlDscLogin @mockDefaultParameters -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors
            )

            $result.Count | Should-Be 0
            $lookupErrors.Count | Should-Be 1
            $lookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDL0001,Get-SqlDscLogin'
            $lookupErrors[0].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $lookupErrors[0].TargetObject | Should-Be 'TestLogin'
        }

        It 'Should throw the missing login error with ErrorAction Stop' {
            $caughtError = { Get-SqlDscLogin @mockDefaultParameters -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'TestLogin')

            $caughtError.FullyQualifiedErrorId | Should-Be 'GSDL0001,Get-SqlDscLogin'
            $caughtError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $caughtError.TargetObject | Should-Be 'TestLogin'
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

        Context 'When the pipeline contains a missing login followed by an existing login' {
            BeforeAll {
                $mockEmptyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            }

            It 'Should send only the existing login to the downstream command' {
                $result = @(
                    @($mockEmptyServer, $mockServerObject) |
                        Get-SqlDscLogin -Name 'TestLogin' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors |
                        ForEach-Object -Process { [PSCustomObject] @{ InputObject = $_ } }
                )

                $result.Count | Should-Be 1
                $result[0].InputObject | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
                $result[0].InputObject.Name | Should-Be 'TestLogin'
                $lookupErrors.Count | Should-Be 1
                $lookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDL0001,Get-SqlDscLogin'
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
