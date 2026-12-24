[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscServerProtocol' -Tag 'Public' {
    Context 'When the SQL Server instance lookup fails for one managed computer' {
        BeforeAll {
            $mockMissingComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockMissingComputer.Name = 'MissingInstance'
            $mockMissingComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()

            $mockFirstProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockFirstProtocol.Name = 'Tcp'
            $mockFirstInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockFirstInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockFirstInstance.ServerProtocols['Tcp'] = $mockFirstProtocol
            $mockFirstComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockFirstComputer.Name = 'FirstInstance'
            $mockFirstComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockFirstComputer.ServerInstances['MSSQLSERVER'] = $mockFirstInstance
            $mockProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockProtocol.Name = 'Tcp'
            $mockInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockInstance.ServerProtocols['Tcp'] = $mockProtocol
            $mockHealthyComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockHealthyComputer.Name = 'HealthyInstance'
            $mockHealthyComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockHealthyComputer.ServerInstances['MSSQLSERVER'] = $mockInstance
            $mockComputers = @($mockFirstComputer, $mockMissingComputer, $mockHealthyComputer)
            $mockParameters = @{
                InstanceName = 'MSSQLSERVER'
                ProtocolName = 'TcpIp'
            }
            $mockExpectedError = InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_InstanceNotFound
            }
            $mockExpectedError = $mockExpectedError -f $mockParameters.InstanceName, $mockMissingComputer.Name

            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                return [PSCustomObject] @{ ShortName = 'Tcp'; DisplayName = 'TCP/IP' }
            }
        }

        It 'Should return only the first and third protocols with ErrorAction Continue' {
            $mockResult = @($mockComputers | Get-SqlDscServerProtocol @mockParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstProtocol
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].FullyQualifiedErrorId | Should-Be 'SqlServerInstanceNotFound,Get-SqlDscServerProtocol'
            $mockResult[1].Exception.Message | Should-Be $mockExpectedError
            $mockResult[1].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $mockResult[1].TargetObject | Should-Be 'MSSQLSERVER'
            $mockResult[2] | Should-BeSame $mockProtocol
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -Times 2 -Scope It
        }

        It 'Should skip the third computer with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockComputers | Get-SqlDscServerProtocol @mockParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.FullyQualifiedErrorId | Should-Be 'SqlServerInstanceNotFound,Get-SqlDscServerProtocol'
            $mockError.Exception.Message | Should-Be $mockExpectedError
            $mockError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $mockError.TargetObject | Should-Be 'MSSQLSERVER'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstProtocol
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -Times 1 -Scope It
        }
    }

    BeforeDiscovery {
        $mockMappingCases = @(
            @{
                MockQuery = 'a named protocol'
                MockProtocolParameters = @{ ProtocolName = 'TcpIp' }
            }
            @{
                MockQuery = 'all protocols'
                MockProtocolParameters = @{}
            }
        )
    }

    Context 'When the mapping for <MockQuery> fails' -ForEach $mockMappingCases {
        BeforeAll {
            $mockErrorMessage = 'Protocol mapping unavailable.'
            $mockErrorRecord = [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new($mockErrorMessage),
                'ProtocolMappingFailed',
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                $MockQuery
            )
            $protocolParameters = @{} + $MockProtocolParameters
            $protocolParameters.ServerName = 'TestServer'
            $protocolParameters.InstanceName = 'MSSQLSERVER'

            Mock -CommandName Get-SqlDscManagedComputerInstance -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            }
            Mock -CommandName Get-SqlDscServerProtocolName -MockWith { throw $mockErrorRecord }
        }

        It 'Should stop at the mapping error with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscServerProtocol @protocolParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockOutput.Count | Should-Be 0
            $mockError.FullyQualifiedErrorId | Should-Be 'ProtocolMappingFailed,Get-SqlDscServerProtocol'
            $mockError.Exception.Message | Should-Be $mockErrorMessage
            $mockError.TargetObject | Should-Be $MockQuery
        }
    }

    Context 'When the collection lookup for <MockQuery> fails' -ForEach $mockMappingCases {
        BeforeEach {
            $mockProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockProtocol.Name = 'Tcp'
            $mockMissingInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockFailingInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockFailingCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockFailingCollection['Tcp'] = $mockProtocol
            $mockLookupException = [System.InvalidOperationException]::new('Server protocol collection lookup failed.')
            $mockFailingCollection.LookupException = $mockLookupException
            $mockFailingCollection.FailingLookupName = if ($MockProtocolParameters.Count) { 'Tcp' } else { 'Np' }
            $mockFailingInstance.ServerProtocols = $mockFailingCollection

            $mockEmptyInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockEmptyInstance.Parent = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockEmptyInstance.Parent.Name = 'TestServer'
            $mockEmptyCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockEmptyInstance.ServerProtocols = $mockEmptyCollection

            $mockHealthyInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockHealthyCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockHealthyCollection['Tcp'] = $mockProtocol
            $mockHealthyInstance.ServerProtocols = $mockHealthyCollection
            $expectedFailingLookups = if ($MockProtocolParameters.Count) { 1 } else { 2 }
            $expectedHealthyLookups = if ($MockProtocolParameters.Count) { 1 } else { 3 }
            $expectedError = InModuleScope -ScriptBlock {
                $script:localizedData.Get_SqlDscServerProtocol_ProtocolsUnavailable
            }
        }

        It 'Should report each lookup failure once and return only the healthy instance protocol' {
            $mockInstances = @($mockMissingInstance, $mockFailingInstance, $mockEmptyInstance, $mockHealthyInstance)
            $parameters = $MockProtocolParameters
            $mockExpectedCount = if ($parameters.Count) { 4 } else { 3 }

            $mockResult = @($mockInstances | Get-SqlDscServerProtocol @parameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be $mockExpectedCount
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSDSP0001,Get-SqlDscServerProtocol'
            $mockResult[0].Exception.Message | Should-Be $expectedError
            $mockResult[0].TargetObject | Should-Be $mockMissingInstance
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.InnerException | Should-BeSame $mockLookupException

            if ($parameters.Count)
            {
                $mockResult[2] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[2].FullyQualifiedErrorId | Should-Be 'SqlServerProtocolNotFound,Get-SqlDscServerProtocol'
                $mockResult[2].CategoryInfo.Category | Should-Be 'ObjectNotFound'
                $mockResult[2].TargetObject | Should-Be $parameters.ProtocolName
            }

            $mockResult[-1] | Should-Be $mockProtocol
            $mockFailingCollection.LookupCount | Should-Be $expectedFailingLookups
            $mockEmptyCollection.LookupCount | Should-Be $expectedHealthyLookups
            $mockHealthyCollection.LookupCount | Should-Be $expectedHealthyLookups
        }

        It 'Should preserve the underlying collection error with ErrorAction Stop' {
            $mockInstances = @($mockFailingInstance, $mockHealthyInstance)
            $parameters = $MockProtocolParameters

            $mockError = {
                $mockInstances | Get-SqlDscServerProtocol @parameters -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.Exception.GetBaseException() | Should-BeSame $mockLookupException
            $mockFailingCollection.LookupCount | Should-Be $expectedFailingLookups
            $mockHealthyCollection.LookupCount | Should-Be 0
        }
    }

    Context 'When Get-ComputerName fails' {
        BeforeAll {
            Mock -CommandName Get-ComputerName -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When testing localized strings' {
        It 'Should have localized string for getting specific protocol state' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocol_GetState | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting all protocols' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocol_GetAllProtocols | Should-BeTruthy
            }
        }

        It 'Should have localized string for protocol not found error' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocol_ProtocolNotFound | Should-BeTruthy
            }
        }
    }

    Context 'When getting server protocol information' {
        BeforeAll {
            # Mock the Get-SqlDscManagedComputerInstance command
            Mock -CommandName Get-SqlDscManagedComputerInstance -MockWith {
                $mockServerInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
                $mockServerInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()

                $mockProtocols = @(
                    @{ Name = 'Tcp'; DisplayName = 'TCP/IP'; IsEnabled = $true }
                    @{ Name = 'Np'; DisplayName = 'Named Pipes'; IsEnabled = $false }
                    @{ Name = 'Sm'; DisplayName = 'Shared Memory'; IsEnabled = $true }
                )

                foreach ($mockProtocol in $mockProtocols)
                {
                    $serverProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
                    $serverProtocol.Name = $mockProtocol.Name
                    $serverProtocol.DisplayName = $mockProtocol.DisplayName
                    $serverProtocol.IsEnabled = $mockProtocol.IsEnabled
                    $mockServerInstance.ServerProtocols[$serverProtocol.Name] = $serverProtocol
                }

                return $mockServerInstance
            }

            # Mock Get-SqlDscServerProtocolName since it's the new command
            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                param($ProtocolName, $All)

                if ($All)
                {
                    return @(
                        [PSCustomObject]@{ Name = 'TcpIp'; DisplayName = 'TCP/IP'; ShortName = 'Tcp' },
                        [PSCustomObject]@{ Name = 'NamedPipes'; DisplayName = 'Named Pipes'; ShortName = 'Np' },
                        [PSCustomObject]@{ Name = 'SharedMemory'; DisplayName = 'Shared Memory'; ShortName = 'Sm' }
                    )
                }
                else
                {
                    switch ($ProtocolName)
                    {
                        'TcpIp' { return [PSCustomObject]@{ Name = 'TcpIp'; DisplayName = 'TCP/IP'; ShortName = 'Tcp' } }
                        'NamedPipes' { return [PSCustomObject]@{ Name = 'NamedPipes'; DisplayName = 'Named Pipes'; ShortName = 'Np' } }
                        'SharedMemory' { return [PSCustomObject]@{ Name = 'SharedMemory'; DisplayName = 'Shared Memory'; ShortName = 'Sm' } }
                    }
                }
            }
        }

        It 'Should return TcpIp protocol information' {
            $result = Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Tcp'
            $result.DisplayName | Should-Be 'TCP/IP'
            $result.IsEnabled | Should-Be $true

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -ParameterFilter {
                $ProtocolName -eq 'TcpIp'
            } -Scope It -Times 1
        }

        It 'Should return NamedPipes protocol information' {
            $result = Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'NamedPipes'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Np'
            $result.DisplayName | Should-Be 'Named Pipes'
            $result.IsEnabled | Should-Be $false

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -ParameterFilter {
                $ProtocolName -eq 'NamedPipes'
            } -Scope It -Times 1
        }

        It 'Should return SharedMemory protocol information' {
            $result = Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'SharedMemory'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Sm'
            $result.DisplayName | Should-Be 'Shared Memory'
            $result.IsEnabled | Should-Be $true

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -ParameterFilter {
                $ProtocolName -eq 'SharedMemory'
            } -Scope It -Times 1
        }

        It 'Should return all protocols when ProtocolName is not specified' {
            $result = Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 3

            $tcpProtocol = $result | Where-Object -FilterScript { $_.Name -eq 'Tcp' }
            $tcpProtocol | Should-BeTruthy
            $tcpProtocol.DisplayName | Should-Be 'TCP/IP'

            $npProtocol = $result | Where-Object -FilterScript { $_.Name -eq 'Np' }
            $npProtocol | Should-BeTruthy
            $npProtocol.DisplayName | Should-Be 'Named Pipes'

            $smProtocol = $result | Where-Object -FilterScript { $_.Name -eq 'Sm' }
            $smProtocol | Should-BeTruthy
            $smProtocol.DisplayName | Should-Be 'Shared Memory'

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -ParameterFilter {
                $All -eq $true
            } -Scope It -Times 1
        }

        It 'Should use specified server name' {
            Mock -CommandName Get-ComputerName -MockWith {
                return 'LocalComputer'
            }

            $null = Get-SqlDscServerProtocol -ServerName 'TestServer' -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp'

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -ParameterFilter {
                $ServerName -eq 'TestServer'
            } -Scope It -Times 1
        }

        It 'Should use local computer name when ServerName is not provided' {
            Mock -CommandName Get-ComputerName -MockWith {
                return 'LocalComputer'
            }

            $null = Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp'

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -ParameterFilter {
                $ServerName -eq 'LocalComputer'
            } -Scope It -Times 1
        }

        It 'Should work with named instances' {
            $result = Get-SqlDscServerProtocol -InstanceName 'SQL2019' -ProtocolName 'TcpIp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Tcp'

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -ParameterFilter {
                $InstanceName -eq 'SQL2019'
            } -Scope It -Times 1
        }
    }

    Context 'When using pipeline with managed computer object' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputerInstance -MockWith {
                $mockServerInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
                $mockServerInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
                $mockProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
                $mockProtocol.Name = 'Tcp'
                $mockProtocol.DisplayName = 'TCP/IP'
                $mockProtocol.IsEnabled = $true
                $mockServerInstance.ServerProtocols['Tcp'] = $mockProtocol

                return $mockServerInstance
            }

            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                return [PSCustomObject]@{ Name = 'TcpIp'; DisplayName = 'TCP/IP'; ShortName = 'Tcp' }
            }

            $mockManagedComputerObject = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockManagedComputerObject.Name = 'TestServer'
        }

        It 'Should work with pipeline input from managed computer object' {
            $result = $mockManagedComputerObject | Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Tcp'

            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -ParameterFilter {
                $ManagedComputerObject -eq $mockManagedComputerObject -and $InstanceName -eq 'MSSQLSERVER'
            } -Scope It -Times 1
        }
    }

    Context 'When using pipeline with managed computer instance object' {
        BeforeAll {
            # Mock Get-SqlDscManagedComputerInstance - it should not be called in this scenario
            Mock -CommandName Get-SqlDscManagedComputerInstance

            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                return [PSCustomObject]@{ Name = 'TcpIp'; DisplayName = 'TCP/IP'; ShortName = 'Tcp' }
            }

            $mockManagedComputerInstanceObject = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()

            # Create a real ServerProtocol object
            $mockServerProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockServerProtocol.Name = 'Tcp'
            $mockServerProtocol.DisplayName = 'TCP/IP'
            $mockServerProtocol.IsEnabled = $true

            # Create a ServerProtocolCollection with indexer support
            $mockServerProtocolCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockServerProtocolCollection['Tcp'] = $mockServerProtocol

            $mockManagedComputerInstanceObject.ServerProtocols = $mockServerProtocolCollection
            $mockManagedComputerInstanceObject.Parent = [PSCustomObject]@{
                Name = 'TestServer'
            }
        }

        It 'Should work with pipeline input from managed computer instance object' {
            $result = $mockManagedComputerInstanceObject | Get-SqlDscServerProtocol -ProtocolName 'TcpIp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'Tcp'

            # Should not call Get-SqlDscManagedComputerInstance when using instance object
            Should-Invoke -CommandName Get-SqlDscManagedComputerInstance -Exactly -Scope It -Times 0
        }
    }

    Context 'When the SQL Server instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputerInstance -MockWith {
                # Mock Get-SqlDscManagedComputerInstance to throw when instance not found
                throw "Could not find SQL Server instance 'NONEXISTENT' on server 'TestServer'"
            }
        }

        It 'Should throw an error when instance is not found' {
            $null = { Get-SqlDscServerProtocol -InstanceName 'NONEXISTENT' -ProtocolName 'TcpIp' } | Should-Throw '*Could not find SQL Server instance*'
        }
    }

    Context 'When the protocol is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputerInstance -MockWith {
                $mockServerInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
                $mockServerInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
                $mockServerInstance.Parent = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
                $mockServerInstance.Parent.Name = 'TestServer'

                return $mockServerInstance
            }

            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                return [PSCustomObject]@{ Name = 'TcpIp'; DisplayName = 'TCP/IP'; ShortName = 'Tcp' }
            }
        }

        It 'Should throw an error when protocol is not found' {
            $null = { Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp' } | Should-Throw '*Could not find server protocol*'
        }

        It 'Should throw terminating error with correct error record properties when protocol is not found' {
            $null = { Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SqlServerProtocolNotFound,Get-SqlDscServerProtocol'
        }
    }

    Context 'When testing parameter sets' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'Get-SqlDscServerProtocol').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscServerProtocol'
                MockParameterSetName   = 'ByServerName'
                MockExpectedParameters = '-InstanceName <string> [-ServerName <string>] [-ProtocolName <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocol'
                MockParameterSetName   = 'ByManagedComputerObject'
                MockExpectedParameters = '-InstanceName <string> -ManagedComputerObject <ManagedComputer> [-ProtocolName <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocol'
                MockParameterSetName   = 'ByManagedComputerInstanceObject'
                MockExpectedParameters = '-ManagedComputerInstanceObject <ServerInstance> [-ProtocolName <string>] [<CommonParameters>]'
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
            (Get-Command -Name 'Get-SqlDscServerProtocol').DefaultParameterSet | Should-Be 'ByServerName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscServerProtocol'
                MockParameterSetName           = 'ByServerName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscServerProtocol'
                MockParameterSetName           = 'ByManagedComputerObject'
                MockExpectedPipelineParameters = @('ManagedComputerObject')
            }
            @{
                MockCommandName                = 'Get-SqlDscServerProtocol'
                MockParameterSetName           = 'ByManagedComputerInstanceObject'
                MockExpectedPipelineParameters = @('ManagedComputerInstanceObject')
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

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-SqlDscServerProtocol'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscServerProtocol').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
