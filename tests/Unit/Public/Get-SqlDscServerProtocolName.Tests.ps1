[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscServerProtocolName' -Tag 'Public' {
    Context 'When testing localized strings' {
        It 'Should have localized string for getting protocol mappings' {
            InModuleScope -ScriptBlock {
                $script:localizedData.ServerProtocolName_GetProtocolMappings | Should-BeTruthy
            }
        }
    }

    Context 'When getting protocol mappings by protocol name' {
        It 'Should return correct mapping for TcpIp protocol' {
            $result = Get-SqlDscServerProtocolName -ProtocolName 'TcpIp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TcpIp'
            $result.DisplayName | Should-Be 'TCP/IP'
            $result.ShortName | Should-Be 'Tcp'
        }

        It 'Should return correct mapping for NamedPipes protocol' {
            $result = Get-SqlDscServerProtocolName -ProtocolName 'NamedPipes'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'NamedPipes'
            $result.DisplayName | Should-Be 'Named Pipes'
            $result.ShortName | Should-Be 'Np'
        }

        It 'Should return correct mapping for SharedMemory protocol' {
            $result = Get-SqlDscServerProtocolName -ProtocolName 'SharedMemory'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'SharedMemory'
            $result.DisplayName | Should-Be 'Shared Memory'
            $result.ShortName | Should-Be 'Sm'
        }
    }

    Context 'When getting protocol mappings by display name' {
        It 'Should return correct mapping for TCP/IP display name' {
            $result = Get-SqlDscServerProtocolName -DisplayName 'TCP/IP'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TcpIp'
            $result.DisplayName | Should-Be 'TCP/IP'
            $result.ShortName | Should-Be 'Tcp'
        }

        It 'Should return correct mapping for Named Pipes display name' {
            $result = Get-SqlDscServerProtocolName -DisplayName 'Named Pipes'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'NamedPipes'
            $result.DisplayName | Should-Be 'Named Pipes'
            $result.ShortName | Should-Be 'Np'
        }

        It 'Should return correct mapping for Shared Memory display name' {
            $result = Get-SqlDscServerProtocolName -DisplayName 'Shared Memory'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'SharedMemory'
            $result.DisplayName | Should-Be 'Shared Memory'
            $result.ShortName | Should-Be 'Sm'
        }
    }

    Context 'When getting protocol mappings by short name' {
        It 'Should return correct mapping for Tcp short name' {
            $result = Get-SqlDscServerProtocolName -ShortName 'Tcp'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TcpIp'
            $result.DisplayName | Should-Be 'TCP/IP'
            $result.ShortName | Should-Be 'Tcp'
        }

        It 'Should return correct mapping for Np short name' {
            $result = Get-SqlDscServerProtocolName -ShortName 'Np'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'NamedPipes'
            $result.DisplayName | Should-Be 'Named Pipes'
            $result.ShortName | Should-Be 'Np'
        }

        It 'Should return correct mapping for Sm short name' {
            $result = Get-SqlDscServerProtocolName -ShortName 'Sm'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'SharedMemory'
            $result.DisplayName | Should-Be 'Shared Memory'
            $result.ShortName | Should-Be 'Sm'
        }
    }

    Context 'When getting all protocol mappings' {
        It 'Should return all three protocol mappings' {
            $result = Get-SqlDscServerProtocolName -All

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 3

            $tcpMapping = $result | Where-Object -FilterScript { $_.Name -eq 'TcpIp' }
            $tcpMapping | Should-BeTruthy
            $tcpMapping.DisplayName | Should-Be 'TCP/IP'
            $tcpMapping.ShortName | Should-Be 'Tcp'

            $npMapping = $result | Where-Object -FilterScript { $_.Name -eq 'NamedPipes' }
            $npMapping | Should-BeTruthy
            $npMapping.DisplayName | Should-Be 'Named Pipes'
            $npMapping.ShortName | Should-Be 'Np'

            $smMapping = $result | Where-Object -FilterScript { $_.Name -eq 'SharedMemory' }
            $smMapping | Should-BeTruthy
            $smMapping.DisplayName | Should-Be 'Shared Memory'
            $smMapping.ShortName | Should-Be 'Sm'
        }

        It 'Should return all protocol mappings when no parameters are specified' {
            $result = Get-SqlDscServerProtocolName

            $result | Should-BeTruthy
            $result | Should-BeCollection -Count 3
        }
    }

    Context 'When testing parameter sets' {
        It 'Should have exactly four parameter sets' {
            (Get-Command -Name 'Get-SqlDscServerProtocolName').ParameterSets.Count | Should-Be 4
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolName'
                MockParameterSetName   = 'ByProtocolName'
                MockExpectedParameters = '-ProtocolName <string> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolName'
                MockParameterSetName   = 'ByDisplayName'
                MockExpectedParameters = '-DisplayName <string> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolName'
                MockParameterSetName   = 'ByShortName'
                MockExpectedParameters = '-ShortName <string> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscServerProtocolName'
                MockParameterSetName   = 'All'
                MockExpectedParameters = '[-All] [<CommonParameters>]'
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

        It 'Should use All as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscServerProtocolName').DefaultParameterSet | Should-Be 'All'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-SqlDscServerProtocolName'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
            @{
                MockCommandName    = 'Get-SqlDscServerProtocolName'
                MockParameterName  = 'DisplayName'
                MockExpectedValues = @('TCP/IP', 'Named Pipes', 'Shared Memory')
            }
            @{
                MockCommandName    = 'Get-SqlDscServerProtocolName'
                MockParameterName  = 'ShortName'
                MockExpectedValues = @('Tcp', 'Np', 'Sm')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscServerProtocolName').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Management.Automation.PSCustomObject')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
