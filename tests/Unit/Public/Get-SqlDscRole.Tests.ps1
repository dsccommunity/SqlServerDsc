[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRole' -Tag 'Public' {
    Context 'When the Roles collection cannot be read' {
        It 'Should stop and preserve the collection error' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.MockRolesException = [System.InvalidOperationException]::new('Collection read failed')

            $mockError = { Get-SqlDscRole -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockServer.MockRolesException
        }
    }

    Context 'When the Roles collection cannot look up a name' {
        It 'Should stop and preserve the lookup error' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockLookupException = [System.InvalidOperationException]::new('Named lookup failed')
            $mockLookupMethod = { throw $mockLookupException }.GetNewClosure()
            Add-Member -InputObject $mockServer.Roles -MemberType ScriptMethod -Name get_Item -Value $mockLookupMethod -Force

            $mockError = { Get-SqlDscRole -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.GetBaseException() | Should-BeSame $mockLookupException
        }
    }

    Context 'When a pipeline contains servers with different collations' {
        It 'Should match the name only on the case-insensitive server' {
            $mockSensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockInsensitiveServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSensitiveServer.Roles = [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal)
            $mockInsensitiveServer.Roles = [System.Collections.Hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
            $mockSensitiveServer.Roles['Sales'] = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockSensitiveServer, 'Sales')
            $mockExpectedPrincipal = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockInsensitiveServer, 'Sales')
            $mockInsensitiveServer.Roles['Sales'] = $mockExpectedPrincipal

            $mockResult = @(
                @($mockSensitiveServer, $mockInsensitiveServer) |
                    Get-SqlDscRole -Name 'sales' -ErrorAction 'SilentlyContinue' -ErrorVariable mockLookupErrors
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockExpectedPrincipal
            $mockLookupErrors.Count | Should-Be 1
            $mockLookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDR0001,Get-SqlDscRole'
        }
    }

    Context 'When the Roles collection cannot refresh' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockServer, 'Sales')
            $mockFirstRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockFirstServer, 'Sales')
            $mockHealthyRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockHealthyServer, 'Sales')
            $mockServer.Roles['Sales'] = $mockCachedRole
            $mockFirstServer.Roles['Sales'] = $mockFirstRole
            $mockHealthyServer.Roles['Sales'] = $mockHealthyRole

            Add-Member -InputObject $mockServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            Add-Member -InputObject $mockFirstServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            Add-Member -InputObject $mockHealthyServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            $mockServers = @($mockFirstServer, $mockServer, $mockHealthyServer)
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Get-SqlDscRole -Name 'Sales' -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstRole
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockHealthyRole
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Get-SqlDscRole -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstRole
        }

        It 'Should return the cached role on an ordinary read' {
            $result = Get-SqlDscRole -ServerObject $mockServer -Name 'Sales'

            $result | Should-BeSame $mockCachedRole
        }
    }

    Context 'When getting all server roles' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                $roleCollection = @(
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'sysadmin')),
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'CustomRole1'))
                )
                return $roleCollection | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should return all roles when no Name parameter is specified' {
            Mock -CommandName 'Write-Verbose'

            $result = Get-SqlDscRole -ServerObject $mockServerObject

            $result | Should-BeCollection -Count 2
            $result[0].Name | Should-Be 'sysadmin'
            $result[1].Name | Should-Be 'CustomRole1'
        }

        It 'Should call Refresh when Refresh parameter is specified' {
            Mock -CommandName 'Write-Verbose'

            $script:refreshCalled = $false
            $mockServerObjectWithRefresh = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectWithRefresh | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectWithRefresh | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                $roleCollection = @(
                    (New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObjectWithRefresh, 'sysadmin'))
                )
                return $roleCollection | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:refreshCalled = $true
                } -PassThru -Force
            } -Force

            $result = Get-SqlDscRole -ServerObject $mockServerObjectWithRefresh -Refresh

            $result | Should-BeCollection -Count 1
            $script:refreshCalled | Should-BeTrue
        }
    }

    Context 'When getting a specific server role' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Roles' -Value {
                return @{
                    'sysadmin' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'sysadmin')
                    'CustomRole1' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.ServerRole' -ArgumentList @($mockServerObject, 'CustomRole1')
                } | Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    # Mock implementation
                } -PassThru -Force
            } -Force
        }

        It 'Should return the specified role when it exists' {
            Mock -CommandName 'Write-Verbose'

            $result = Get-SqlDscRole -ServerObject $mockServerObject -Name 'sysadmin'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'sysadmin'
        }

        It 'Should throw the correct error when the specified role does not exist' {
            Mock -CommandName 'Write-Verbose'

            # Test the exact error message first
            $expectedMessage = 'Server role ''NonExistentRole'' was not found. (GSDR0001)'

            $null = { Get-SqlDscRole -ServerObject $mockServerObject -Name 'NonExistentRole' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage $expectedMessage
        }

        It 'Should return empty result when ignoring the error' {
            Mock -CommandName 'Write-Verbose'

            $result = Get-SqlDscRole -ServerObject $mockServerObject -Name 'NonExistentRole' -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRole').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRole'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <String>] [-Refresh] [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscRole'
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRole').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.ServerRole[]')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
