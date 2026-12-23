[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscServerProtocol' -Tag 'Public' {
    Context 'When the SQL Server instance lookup fails for one managed computer' {
        BeforeAll {
            $mockMissingComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockMissingComputer.Name = 'MissingInstance'
            $mockMissingComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()

            $mockProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockProtocol.Name = 'Tcp'
            $mockInstance = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstance]::CreateTypeInstance()
            $mockInstance.ServerProtocols = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocolCollection]::CreateTypeInstance()
            $mockInstance.ServerProtocols['Tcp'] = $mockProtocol
            $mockHealthyComputer = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockHealthyComputer.Name = 'HealthyInstance'
            $mockHealthyComputer.ServerInstances = [Microsoft.SqlServer.Management.Smo.Wmi.ServerInstanceCollection]::CreateTypeInstance()
            $mockHealthyComputer.ServerInstances['MSSQLSERVER'] = $mockInstance
            $mockComputers = @($mockMissingComputer, $mockHealthyComputer)
            $parameters = @{
                InstanceName = 'MSSQLSERVER'
                ProtocolName = 'TcpIp'
            }
            $expectedError = InModuleScope -ScriptBlock {
                $script:localizedData.ManagedComputerInstance_InstanceNotFound
            }
            $expectedError = $expectedError -f $parameters.InstanceName, $mockMissingComputer.Name

            Mock -CommandName Get-SqlDscServerProtocolName -MockWith {
                return [PSCustomObject] @{ ShortName = 'Tcp'; DisplayName = 'TCP/IP' }
            }
        }

        It 'Should return only the protocol for the next computer and preserve the instance error by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { $mockComputers | Get-SqlDscServerProtocol @parameters }

            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-Be $mockProtocol
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'SqlServerInstanceNotFound,Get-SqlDscServerProtocol'
            $result.Errors[0].Exception.Message | Should-Be $expectedError
            $result.Errors[0].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $result.Errors[0].TargetObject | Should-Be 'MSSQLSERVER'
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Get-SqlDscServerProtocolName -Exactly -Times 1 -Scope It
        }

        It 'Should stop before any protocol mapping with ErrorAction Stop' {
            $caughtError = $null
            $output = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                $mockComputers | Get-SqlDscServerProtocol @parameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
                $callerContinued = $true
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $output.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be 'SqlServerInstanceNotFound,Get-SqlDscServerProtocol'
            $caughtError.Exception.Message | Should-Be $expectedError
            $caughtError.TargetObject | Should-Be 'MSSQLSERVER'
            $callerContinued | Should-BeFalse
            Should-NotInvoke -CommandName Get-SqlDscServerProtocolName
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

        It 'Should report only the original mapping error and let the caller continue by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Get-SqlDscServerProtocol @protocolParameters }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'ProtocolMappingFailed,Get-SqlDscServerProtocol'
            $result.Errors[0].Exception.Message | Should-Be $mockErrorMessage
            $result.Errors[0].TargetObject | Should-Be $MockQuery
            $result.Continued | Should-BeTrue
        }

        It 'Should stop at the mapping error with ErrorAction Stop' {
            $caughtError = $null
            $output = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false

            try
            {
                Get-SqlDscServerProtocol @protocolParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
                $callerContinued = $true
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $output.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be 'ProtocolMappingFailed,Get-SqlDscServerProtocol'
            $caughtError.Exception.Message | Should-Be $mockErrorMessage
            $caughtError.TargetObject | Should-Be $MockQuery
            $callerContinued | Should-BeFalse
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
                Should-Throw -ExceptionMessage 'Lookup failed'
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
                $mockServerInstance = [PSCustomObject]@{
                    ServerProtocols = @{
                        'Tcp' = [PSCustomObject]@{
                            Name = 'Tcp'
                            DisplayName = 'TCP/IP'
                            IsEnabled = $true
                            ProtocolProperties = @{
                                ListenOnAllIPs = $true
                                KeepAlive = 30000
                            }
                        }
                        'Np' = [PSCustomObject]@{
                            Name = 'Np'
                            DisplayName = 'Named Pipes'
                            IsEnabled = $false
                        }
                        'Sm' = [PSCustomObject]@{
                            Name = 'Sm'
                            DisplayName = 'Shared Memory'
                            IsEnabled = $true
                        }
                    }
                    Parent = [PSCustomObject]@{
                        Name = 'TestServer'
                    }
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
                $mockServerInstance = [PSCustomObject]@{
                    ServerProtocols = @{
                        'Tcp' = [PSCustomObject]@{
                            Name = 'Tcp'
                            DisplayName = 'TCP/IP'
                            IsEnabled = $true
                        }
                    }
                    Parent = [PSCustomObject]@{
                        Name = 'TestServer'
                    }
                }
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
                $mockServerInstance = [PSCustomObject]@{
                    ServerProtocols = @{
                        # Missing the Tcp protocol
                    }
                    Parent = [PSCustomObject]@{
                        Name = 'TestServer'
                    }
                }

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
            $null = { Get-SqlDscServerProtocol -InstanceName 'MSSQLSERVER' -ProtocolName 'TcpIp' } | Should-Throw -FullyQualifiedErrorId 'SqlServerProtocolNotFound,Get-SqlDscServerProtocol'
        }
    }

    Context 'When testing parameter sets' {
        It 'Should have the correct parameters in parameter set ByServerName' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByServerName'
                ExpectedParameters = '-InstanceName <string> [-ServerName <string>] [-ProtocolName <string>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscServerProtocol').ParameterSets |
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
                ExpectedParameters = '-InstanceName <string> -ManagedComputerObject <ManagedComputer> [-ProtocolName <string>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscServerProtocol').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have the correct parameters in parameter set ByManagedComputerInstanceObject' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByManagedComputerInstanceObject'
                ExpectedParameters = '-ManagedComputerInstanceObject <ServerInstance> [-ProtocolName <string>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscServerProtocol').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have InstanceName as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscServerProtocol').Parameters['InstanceName']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have ProtocolName as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscServerProtocol').Parameters['ProtocolName']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have ServerName as an optional parameter in ByServerName parameter set' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscServerProtocol').Parameters['ServerName']
            $parameterSetAttribute = $parameterInfo.Attributes | Where-Object -FilterScript { $_.ParameterSetName -eq 'ByServerName' }
            $parameterSetAttribute.Mandatory | Should-BeFalse
        }

        It 'Should have ManagedComputerObject as a pipeline parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscServerProtocol').Parameters['ManagedComputerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-NotContainCollection $false
        }

        It 'Should have ManagedComputerInstanceObject as a pipeline parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscServerProtocol').Parameters['ManagedComputerInstanceObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-NotContainCollection $false
        }
    }
}
