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
                Should-Throw -ExceptionMessage 'Lookup failed'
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
            $null = { Get-SqlDscManagedComputerInstance -ServerName 'TestServer' -InstanceName 'NonExistent' } | Should-Throw -ExceptionMessage '*Could not find SQL Server instance*NonExistent*TestServer*'
        }

        It 'Should throw terminating error with correct error record properties when instance does not exist' {
            $null = { Get-SqlDscManagedComputerInstance -ServerName 'TestServer' -InstanceName 'NonExistent' } | Should-Throw -FullyQualifiedErrorId 'SqlServerInstanceNotFound,Get-SqlDscManagedComputerInstance'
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

        It 'Should throw terminating error when instance does not exist using pipeline' {
            $null = { $mockManagedComputerObject | Get-SqlDscManagedComputerInstance -InstanceName 'NonExistent' } | Should-Throw -ExceptionMessage '*Could not find SQL Server instance*NonExistent*TestServer*'
        }
    }

    Context 'When parameter sets are used correctly' {
        It 'Should have the correct parameters in parameter set ByServerName' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByServerName'
                ExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscManagedComputerInstance').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have the correct parameters in parameter set ByManagedComputerObject' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByManagedComputerObject'
                ExpectedParameters = '-ManagedComputerObject <ManagedComputer> [-InstanceName <string>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscManagedComputerInstance').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When parameter properties are validated' {
        It 'Should have ManagedComputerObject as a pipeline parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscManagedComputerInstance').Parameters['ManagedComputerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ManagedComputerObject as a mandatory parameter in ByManagedComputerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscManagedComputerInstance').Parameters['ManagedComputerObject']
            $parameterSetAttribute = $parameterInfo.Attributes | Where-Object -FilterScript { $_.ParameterSetName -eq 'ByManagedComputerObject' }
            $parameterSetAttribute.Mandatory | Should-BeTrue
        }
    }
}
