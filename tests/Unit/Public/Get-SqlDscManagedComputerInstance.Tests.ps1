[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscManagedComputerInstance' -Tag 'Public' {
    Context 'When Get-SqlDscManagedComputer fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputer -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscManagedComputerInstance -InstanceName 'Named' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    BeforeDiscovery {
        $lookupCases = @(
            @{
                Lookup = 'collection getter'
                InstanceParameters = @{ InstanceName = 'MSSQLSERVER' }
                ExpectedFailedLookups = 0
            }
            @{ Lookup = 'collection getter for all instances'; InstanceParameters = @{}; ExpectedFailedLookups = 0 }
            @{
                Lookup = 'collection indexer'
                InstanceParameters = @{ InstanceName = 'MSSQLSERVER' }
                ExpectedFailedLookups = 1
            }
        )
    }

    Context 'When the <Lookup> fails' -ForEach $lookupCases {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputer -MockWith { return $mockFailingComputer }
        }

        BeforeEach {
            $mockException = [System.InvalidOperationException]::new('Server instance lookup failed.')
            $mockFailingCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockFailingComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockFailingComputer.ServerInstances = $mockFailingCollection

            if ($ExpectedFailedLookups -eq 1)
            {
                $mockFailingCollection.LookupException = $mockException
            }
            else
            {
                $mockFailingComputer.ServerInstancesException = $mockException
            }

            $mockHealthyInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockHealthyComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockHealthyComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockHealthyComputer.ServerInstances['MSSQLSERVER'] = $mockHealthyInstance
        }

        It 'Should report the original error once and return the instance for the next computer' {
            $mockComputers = @($mockFailingComputer, $mockHealthyComputer)

            $mockResult = @($mockComputers | Get-SqlDscManagedComputerInstance @InstanceParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.InnerException | Should-BeSame $mockException
            $mockResult[1] | Should-Be $mockHealthyInstance
            $mockFailingCollection.LookupCount | Should-Be $ExpectedFailedLookups
            $mockHealthyComputer.ServerInstances.LookupCount | Should-Be $InstanceParameters.Count
        }

        It 'Should preserve the server name lookup exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscManagedComputerInstance -ServerName 'TestServer' @InstanceParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw

            $mockOutput.Count | Should-Be 0
            $mockError.Exception.InnerException | Should-BeSame $mockException
            $mockFailingCollection.LookupCount | Should-Be $ExpectedFailedLookups
            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the server instance collection is unavailable' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputer
        }

        It 'Should report the localized collection error' {
            $mockComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $expectedError = InModuleScope -ScriptBlock {
                $script:localizedData.Get_SqlDscManagedComputerInstance_InstancesUnavailable
            }

            $mockResult = @($mockComputer | Get-SqlDscManagedComputerInstance -InstanceName 'MSSQLSERVER' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSDMCI0001,Get-SqlDscManagedComputerInstance'
            $mockResult[0].Exception.Message | Should-Be $expectedError
            $mockResult[0].TargetObject | Should-Be $mockComputer
            Should-NotInvoke -CommandName Get-SqlDscManagedComputer
        }
    }

    Context 'When testing localized strings' {
        It 'Should have localized string for getting instance from server' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_GetFromServer | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting instance from object' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_GetFromObject | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting specific instance' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_GetSpecificInstance | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting all instances' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_GetAllInstances | Should-BeTruthy
            }
        }

        It 'Should have localized string for instance not found error' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_InstanceNotFound | Should-BeTruthy
            }
        }
    }

    Context 'When getting server instance by server name' {
        BeforeAll {
            Mock -CommandName Get-ComputerName -MockWith {
                return 'LocalServer'
            }

            Mock -CommandName Get-SqlDscManagedComputer -MockWith {
                $mockServerInstance1 = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
                $mockServerInstance1.Name = 'MSSQLSERVER'

                $mockServerInstance2 = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
                $mockServerInstance2.Name = 'SQL2019'

                $mockServerInstanceCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
                $mockServerInstanceCollection['MSSQLSERVER'] = $mockServerInstance1
                $mockServerInstanceCollection['SQL2019'] = $mockServerInstance2

                $mockManagedComputerObject = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
                $mockManagedComputerObject.Name = 'TestServer'
                $mockManagedComputerObject.ServerInstances = $mockServerInstanceCollection

                return $mockManagedComputerObject
            }
        }

        It 'Should use local computer name when ServerName is not provided' {
            $result = Get-SqlDscManagedComputerInstance -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance'
            Should-Invoke -CommandName Get-ComputerName -Exactly -Times 1
            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -ParameterFilter {
                $ServerName -eq 'LocalServer'
            } -Times 1
        }

        It 'Should return specific instance when InstanceName is provided' {
            $result = Get-SqlDscManagedComputerInstance -ServerName 'TestServer' -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance'
            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Times 1
        }

        It 'Should return all instances when InstanceName is not provided' {
            $result = Get-SqlDscManagedComputerInstance -ServerName 'TestServer'

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 2
            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Times 1
        }

        It 'Should throw terminating error when instance does not exist' {
            $null = { Get-SqlDscManagedComputerInstance -ServerName 'TestServer' -InstanceName 'NonExistent' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Could not find SQL Server instance*NonExistent*TestServer*'
        }

        It 'Should throw terminating error with correct error record properties when instance does not exist' {
            $null = { Get-SqlDscManagedComputerInstance -ServerName 'TestServer' -InstanceName 'NonExistent' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SqlServerInstanceNotFound,Get-SqlDscManagedComputerInstance'
        }
    }

    Context 'When getting server instance by managed computer object' {
        BeforeAll {
            $mockServerInstance1 = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockServerInstance1.Name = 'MSSQLSERVER'

            $mockServerInstance2 = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockServerInstance2.Name = 'SQL2019'

            $mockServerInstanceCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockServerInstanceCollection['MSSQLSERVER'] = $mockServerInstance1
            $mockServerInstanceCollection['SQL2019'] = $mockServerInstance2

            $mockManagedComputerObject = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockManagedComputerObject.Name = 'TestServer'
            $mockManagedComputerObject.ServerInstances = $mockServerInstanceCollection
        }

        It 'Should return specific instance from managed computer object' {
            $result = $mockManagedComputerObject | Get-SqlDscManagedComputerInstance -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance'
        }

        It 'Should return all instances from managed computer object' {
            $result = $mockManagedComputerObject | Get-SqlDscManagedComputerInstance

            $result | Should-BeTruthy
        }

        It 'Should report a missing instance error for a managed computer' {
            $mockResult = @($mockManagedComputerObject | Get-SqlDscManagedComputerInstance -InstanceName 'NonExistent' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'SqlServerInstanceNotFound,Get-SqlDscManagedComputerInstance'
        }
    }

    Context 'When parameter sets are used correctly' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscManagedComputerInstance').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscManagedComputerInstance'
                MockParameterSetName   = 'ByServerName'
                MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscManagedComputerInstance'
                MockParameterSetName   = 'ByManagedComputerObject'
                MockExpectedParameters = '-ManagedComputerObject <ManagedComputer> [-InstanceName <string>] [<CommonParameters>]'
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

        It 'Should use ByServerName as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscManagedComputerInstance').DefaultParameterSet | Should-Be 'ByServerName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscManagedComputerInstance'
                MockParameterSetName           = 'ByServerName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscManagedComputerInstance'
                MockParameterSetName           = 'ByManagedComputerObject'
                MockExpectedPipelineParameters = @('ManagedComputerObject')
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscManagedComputerInstance').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
