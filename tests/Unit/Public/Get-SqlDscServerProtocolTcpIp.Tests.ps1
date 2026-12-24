[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscServerProtocolTcpIp' -Tag 'Public' {
    Context 'When Get-ComputerName fails' {
        BeforeAll {
            Mock -CommandName Get-ComputerName -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the TCP/IP protocol lookup fails' {
        BeforeAll {
            $mockErrorMessage = 'TCP/IP lookup failed.'
            $mockErrorRecord = [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new($mockErrorMessage),
                'TcpIpLookupFailed',
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                'TcpIp'
            )
            $parameters = @{
                ServerName = 'TestServer'
                InstanceName = 'MSSQLSERVER'
                IpAddressGroup = 'IPAll'
            }

            Mock -CommandName Get-SqlDscServerProtocol -MockWith { throw $mockErrorRecord }
        }

        It 'Should report only the TCP/IP lookup error' {
            $failure = { Get-SqlDscServerProtocolTcpIp @parameters } | Should-Throw

            $failure.FullyQualifiedErrorId | Should-Be 'TcpIpLookupFailed,Get-SqlDscServerProtocolTcpIp'
            $failure.Exception.Message | Should-Be $mockErrorMessage
            $failure.TargetObject | Should-Be 'TcpIp'
            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -Times 1 -Scope It -ParameterFilter {
                $ProtocolName -eq 'TcpIp'
            }
        }

        It 'Should stop at the TCP/IP lookup error with ErrorAction Stop' {
            $caughtError = $null
            $output = [System.Collections.Generic.List[object]]::new()

            try
            {
                Get-SqlDscServerProtocolTcpIp @parameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $output.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be 'TcpIpLookupFailed,Get-SqlDscServerProtocolTcpIp'
            $caughtError.Exception.Message | Should-Be $mockErrorMessage
            $caughtError.TargetObject | Should-Be 'TcpIp'
        }
    }

    Context 'When a TCP/IP collection is unavailable' {
        BeforeEach {
            $mockMissingProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockMissingProtocol.Name = 'Tcp'
            $mockFailingProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockFailingProtocol.Name = 'Tcp'
            $mockLookupException = [System.InvalidOperationException]::new('TCP/IP address collection lookup failed.')
            $mockFailingAddresses = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()
            $mockFailingAddresses.LookupException = $mockLookupException
            $mockFailingProtocol.IPAddresses = $mockFailingAddresses

            $mockEmptyProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockEmptyProtocol.Name = 'Tcp'
            $mockEmptyAddresses = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()
            $mockEmptyProtocol.IPAddresses = $mockEmptyAddresses

            $mockAddress = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddress]::CreateTypeInstance()
            $mockAddress.Name = 'IPAll'
            $mockHealthyProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockHealthyProtocol.Name = 'Tcp'
            $mockHealthyAddresses = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()
            $mockHealthyAddresses['IPAll'] = $mockAddress
            $mockHealthyProtocol.IPAddresses = $mockHealthyAddresses
            $expectedError = InModuleScope -ScriptBlock {
                $script:localizedData.Get_SqlDscServerProtocolTcpIp_IpAddressesUnavailable
            }
        }

        It 'Should report each address lookup failure once and return only the healthy protocol address' {
            $mockProtocols = @($mockMissingProtocol, $mockFailingProtocol, $mockEmptyProtocol, $mockHealthyProtocol)
            $records = @($mockProtocols | Get-SqlDscServerProtocolTcpIp -IpAddressGroup 'IPAll' -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-Be $mockAddress
            $commandErrors.Count | Should-Be 3
            $commandErrors[0].FullyQualifiedErrorId | Should-Be 'GSDSPTI0001,Get-SqlDscServerProtocolTcpIp'
            $commandErrors[0].Exception.Message | Should-Be $expectedError
            $commandErrors[0].TargetObject | Should-Be $mockMissingProtocol
            [System.Object]::ReferenceEquals($commandErrors[1].Exception.InnerException, $mockLookupException) |
                Should-BeTrue
            $commandErrors[2].FullyQualifiedErrorId | Should-Be 'IpAddressGroupNotFound,Get-SqlDscServerProtocolTcpIp'
            $commandErrors[2].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $commandErrors[2].TargetObject | Should-Be 'IPAll'
            $mockFailingAddresses.LookupCount | Should-Be 1
            $mockEmptyAddresses.LookupCount | Should-Be 1
            $mockHealthyAddresses.LookupCount | Should-Be 1
        }

        It 'Should report the unavailable collection and return all addresses from the healthy protocol' {
            $mockProtocols = @($mockMissingProtocol, $mockHealthyProtocol)
            $records = @($mockProtocols | Get-SqlDscServerProtocolTcpIp -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-Be $mockAddress
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be 'GSDSPTI0001,Get-SqlDscServerProtocolTcpIp'
            $mockHealthyAddresses.LookupCount | Should-Be 0
        }

        It 'Should preserve the underlying address lookup error with ErrorAction Stop' {
            $caughtError = $null
            $mockProtocols = @($mockFailingProtocol, $mockHealthyProtocol)

            try
            {
                $null = $mockProtocols | Get-SqlDscServerProtocolTcpIp -IpAddressGroup 'IPAll' -ErrorAction 'Stop'
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            [System.Object]::ReferenceEquals($caughtError.Exception, $mockLookupException) | Should-BeTrue
            $mockFailingAddresses.LookupCount | Should-Be 1
            $mockHealthyAddresses.LookupCount | Should-Be 0
        }
    }

    Context 'When testing localized strings' {
        It 'Should have localized string for getting specific IP address group' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_GetIpAddressGroup | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting all IP address groups' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_GetAllIpAddressGroups | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting IP address group from protocol' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_GetIpAddressGroupFromProtocol | Should-BeTruthy
            }
        }

        It 'Should have localized string for getting all IP address groups from protocol' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_GetAllIpAddressGroupsFromProtocol | Should-BeTruthy
            }
        }

        It 'Should have localized string for invalid protocol error' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_InvalidProtocol | Should-BeTruthy
            }
        }

        It 'Should have localized string for IP address group not found error' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolTcpIp_IpAddressGroupNotFound | Should-BeTruthy
            }
        }
    }

    Context 'When getting TCP/IP address group information using server name and instance name' {
        BeforeAll {
            # Create mock ServerIPAddress objects
            $mockIpAllAddress = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddress]::CreateTypeInstance()
            $mockIpAllAddress.Name = 'IPAll'

            $mockIpAllProperties = [Microsoft.SqlServer.Management.Smo.Wmi.IPAddressPropertyCollection]::CreateTypeInstance()

            $mockTcpPortProperty = [Microsoft.SqlServer.Management.Smo.Wmi.ProtocolProperty]::CreateTypeInstance()
            $mockTcpPortProperty.Name = 'TcpPort'
            $mockTcpPortProperty.Value = '1433'
            $mockIpAllProperties['TcpPort'] = $mockTcpPortProperty

            $mockTcpDynamicPortsProperty = [Microsoft.SqlServer.Management.Smo.Wmi.ProtocolProperty]::CreateTypeInstance()
            $mockTcpDynamicPortsProperty.Name = 'TcpDynamicPorts'
            $mockTcpDynamicPortsProperty.Value = ''
            $mockIpAllProperties['TcpDynamicPorts'] = $mockTcpDynamicPortsProperty

            $mockIpAllAddress.IPAddressProperties = $mockIpAllProperties

            # Create mock IP1 address
            $mockIp1Address = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddress]::CreateTypeInstance()
            $mockIp1Address.Name = 'IP1'

            $mockIp1Properties = [Microsoft.SqlServer.Management.Smo.Wmi.IPAddressPropertyCollection]::CreateTypeInstance()

            $mockIp1TcpPortProperty = [Microsoft.SqlServer.Management.Smo.Wmi.ProtocolProperty]::CreateTypeInstance()
            $mockIp1TcpPortProperty.Name = 'TcpPort'
            $mockIp1TcpPortProperty.Value = '1434'
            $mockIp1Properties['TcpPort'] = $mockIp1TcpPortProperty

            $mockIp1Address.IPAddressProperties = $mockIp1Properties

            # Create ServerIPAddressCollection with both addresses
            $mockIpAddressCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()
            $mockIpAddressCollection['IPAll'] = $mockIpAllAddress
            $mockIpAddressCollection['IP1'] = $mockIp1Address

            # Create mock ServerProtocol
            $mockServerProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockServerProtocol.Name = 'Tcp'
            $mockServerProtocol.DisplayName = 'TCP/IP'
            $mockServerProtocol.IPAddresses = $mockIpAddressCollection

            Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                return $mockServerProtocol
            }

            Mock -CommandName Get-ComputerName -MockWith {
                return 'LocalComputer'
            }
        }

        It 'Should return IPAll address group when specified' {
            $result = Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'IPAll'
            $result.IPAddressProperties['TcpPort'].Value | Should-Be '1433'

            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -ParameterFilter {
                $InstanceName -eq 'MSSQLSERVER' -and $ProtocolName -eq 'TcpIp'
            } -Scope It -Times 1
        }

        It 'Should return IP1 address group when specified' {
            $result = Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IP1'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'IP1'
            $result.IPAddressProperties['TcpPort'].Value | Should-Be '1434'
        }

        It 'Should return all IP address groups when IpAddressGroup is not specified' {
            $result = Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER'

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 2

            $ipAll = $result | Where-Object -FilterScript { $_.Name -eq 'IPAll' }
            $ipAll | Should-BeTruthy

            $ip1 = $result | Where-Object -FilterScript { $_.Name -eq 'IP1' }
            $ip1 | Should-BeTruthy
        }

        It 'Should use specified server name' {
            $null = Get-SqlDscServerProtocolTcpIp -ServerName 'TestServer' -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll'

            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -ParameterFilter {
                $ServerName -eq 'TestServer'
            } -Scope It -Times 1
        }

        It 'Should use local computer name when ServerName is not provided' {
            $null = Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll'

            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -ParameterFilter {
                $ServerName -eq 'LocalComputer'
            } -Scope It -Times 1
        }
    }

    Context 'When using pipeline with server protocol object' {
        BeforeAll {
            # Create mock ServerIPAddress objects
            $mockIpAllAddress = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddress]::CreateTypeInstance()
            $mockIpAllAddress.Name = 'IPAll'

            $mockIpAllProperties = [Microsoft.SqlServer.Management.Smo.Wmi.IPAddressPropertyCollection]::CreateTypeInstance()

            $mockTcpPortProperty = [Microsoft.SqlServer.Management.Smo.Wmi.ProtocolProperty]::CreateTypeInstance()
            $mockTcpPortProperty.Name = 'TcpPort'
            $mockTcpPortProperty.Value = '1433'
            $mockIpAllProperties['TcpPort'] = $mockTcpPortProperty

            $mockIpAllAddress.IPAddressProperties = $mockIpAllProperties

            # Create ServerIPAddressCollection
            $mockIpAddressCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()
            $mockIpAddressCollection['IPAll'] = $mockIpAllAddress

            # Create mock ServerProtocol
            $script:mockServerProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $script:mockServerProtocol.Name = 'Tcp'
            $script:mockServerProtocol.DisplayName = 'TCP/IP'
            $script:mockServerProtocol.IPAddresses = $mockIpAddressCollection

            # Should not call Get-SqlDscServerProtocol when using pipeline
            Mock -CommandName Get-SqlDscServerProtocol
        }

        It 'Should work with pipeline input from server protocol object' {
            $result = $script:mockServerProtocol | Get-SqlDscServerProtocolTcpIp -IpAddressGroup 'IPAll'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'IPAll'

            # Should not call Get-SqlDscServerProtocol when using pipeline
            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -Scope It -Times 0
        }

        It 'Should return all IP address groups from pipeline input' {
            $result = $script:mockServerProtocol | Get-SqlDscServerProtocolTcpIp

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 1
            $result.Name | Should-Be 'IPAll'

            Should-Invoke -CommandName Get-SqlDscServerProtocol -Exactly -Scope It -Times 0
        }
    }

    Context 'When passing non-TcpIp protocol object via pipeline' {
        BeforeAll {
            # Create a NamedPipes protocol object
            $script:mockNamedPipesProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $script:mockNamedPipesProtocol.Name = 'Np'
            $script:mockNamedPipesProtocol.DisplayName = 'Named Pipes'
        }

        It 'Should throw an error when protocol is not TcpIp' {
            $null = { $script:mockNamedPipesProtocol | Get-SqlDscServerProtocolTcpIp } | Should-Throw '*is not the TCP/IP protocol*'
        }

        It 'Should throw terminating error with correct error record properties' {
            $null = { $script:mockNamedPipesProtocol | Get-SqlDscServerProtocolTcpIp } | Should-Throw -FullyQualifiedErrorId 'InvalidServerProtocol,Get-SqlDscServerProtocolTcpIp'
        }
    }

    Context 'When the IP address group is not found' {
        BeforeAll {
            # Create empty ServerIPAddressCollection
            $mockEmptyIpAddressCollection = [Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddressCollection]::CreateTypeInstance()

            # Create mock ServerProtocol with no IP addresses
            $mockServerProtocol = [Microsoft.SqlServer.Management.Smo.Wmi.ServerProtocol]::CreateTypeInstance()
            $mockServerProtocol.Name = 'Tcp'
            $mockServerProtocol.DisplayName = 'TCP/IP'
            $mockServerProtocol.IPAddresses = $mockEmptyIpAddressCollection

            Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                return $mockServerProtocol
            }

            Mock -CommandName Get-ComputerName -MockWith {
                return 'LocalComputer'
            }
        }

        It 'Should throw an error when IP address group is not found' {
            $null = { Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll' } | Should-Throw '*Could not find TCP/IP address group*'
        }

        It 'Should throw terminating error with correct error record properties' {
            $null = { Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER' -IpAddressGroup 'IPAll' } | Should-Throw -FullyQualifiedErrorId 'IpAddressGroupNotFound,Get-SqlDscServerProtocolTcpIp'
        }

        It 'Should return null when no IP address groups exist and IpAddressGroup is not specified' {
            $result = Get-SqlDscServerProtocolTcpIp -InstanceName 'MSSQLSERVER'

            $result | Should-BeFalsy
        }
    }

    Context 'When testing parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Get-SqlDscServerProtocolTcpIp').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolTcpIp'
                MockParameterSetName   = 'ByServerName'
                MockExpectedParameters = '-InstanceName <string> [-ServerName <string>] [-IpAddressGroup <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolTcpIp'
                MockParameterSetName   = 'ByServerProtocolObject'
                MockExpectedParameters = '-ServerProtocolObject <ServerProtocol> [-IpAddressGroup <string>] [<CommonParameters>]'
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
            (Get-Command -Name 'Get-SqlDscServerProtocolTcpIp').DefaultParameterSet | Should-Be 'ByServerName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscServerProtocolTcpIp'
                MockParameterSetName           = 'ByServerName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscServerProtocolTcpIp'
                MockParameterSetName           = 'ByServerProtocolObject'
                MockExpectedPipelineParameters = @('ServerProtocolObject')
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscServerProtocolTcpIp').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Wmi.ServerIPAddress')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
