[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRole' -Tag 'Public' {
    Context 'When the principal collection is unavailable' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Roles = $null
        }

        It 'Should propagate the lookup error' {
            $null = { Get-SqlDscRole -ServerObject $mockServer -Name 'Sales' } |
                Should-Throw -FullyQualifiedErrorId 'NullArray,Get-SqlDscRole'
        }
    }

    Context 'When the Roles collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockHealthyServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockCachedRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockServer, 'Sales')
            $mockHealthyRole = [Microsoft.SqlServer.Management.Smo.ServerRole]::new($mockHealthyServer, 'Sales')
            $mockServer.Roles['Sales'] = $mockCachedRole
            $mockHealthyServer.Roles['Sales'] = $mockHealthyRole

            Add-Member -InputObject $mockServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }

            Add-Member -InputObject $mockHealthyServer.Roles -MemberType ScriptMethod -Name Refresh -Value {
                return
            }
            $mockServers = @($mockServer, $mockHealthyServer)
        }

        It 'Should report the failure and only return the role from the next server' {
            $records = @($mockServers | Get-SqlDscRole -Name 'Sales' -Refresh -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockHealthyRole
        }

        It 'Should let a guarded caller catch the refresh failure before any output' {
            $refreshError = $null
            $roleOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                $mockServers | Get-SqlDscRole -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $roleOutput.Add($_) }
            }
            catch [System.Management.Automation.MethodInvocationException]
            {
                $refreshError = $_
            }

            $refreshError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $roleOutput.Count | Should-Be 0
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
