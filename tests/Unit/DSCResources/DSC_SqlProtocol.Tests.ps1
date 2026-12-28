<#
    .SYNOPSIS
        Unit test for DSC_SqlProtocol DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlProtocol'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlProtocol command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-TargetResource'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' -Tag 'Test' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Compare-TargetResourceState metadata' -Tag 'Compare' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Compare-TargetResourceState').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Compare-TargetResourceState'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' -Tag 'Set' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'ProtocolName'
                MockExpectedValues = @('TcpIp', 'NamedPipes', 'SharedMemory')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }
}

Describe 'SqlProtocol\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        <#
            It is possible to mock cmdlets from the common modules without
            scoping them to the module's scope since they are imported by
            the module that is being tested.
        #>
        Mock -CommandName Import-SqlDscPreferredModule

        <#
            This sets a variable inside the module scope. The name of the
            variable starts with 'mock' so it is unique and does not override
            a real variable inside any of the module's functions.
        #>
        InModuleScope -ScriptBlock {
            $script:mockInstanceName = 'DSCTEST'
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the SQL Server instance does not exist' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerProtocol
            }

            It 'Should return the correct values' {
                <#
                    Using InModuleScope to explicit define what functions is tested
                    when several DSC resource are imported which all have the same
                    exported function names (Get-, Set-, Test-TargetResource).
                #>
                InModuleScope -ScriptBlock {
                    <#
                        We want to test that functions aligns with a certain strict mode,
                        but not necessarily want to enforce if during runtime in a user
                        environment. This enables strict mode in the module's scope when
                        the tests run.
                    #>
                    Set-StrictMode -Version 1.0

                    $getTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'TcpIp'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.InstanceName | Should-Be $mockInstanceName
                    $getTargetResourceResult.ProtocolName | Should-Be 'TcpIp'
                    # Use the helper function from inside the module (DscResource.Common).
                    $getTargetResourceResult.ServerName | Should-Be (Get-ComputerName)
                    $getTargetResourceResult.SuppressRestart | Should-BeFalse
                    $getTargetResourceResult.RestartTimeout | Should-Be 120
                    $getTargetResourceResult.Enabled | Should-BeFalse
                    $getTargetResourceResult.ListenOnAllIpAddresses | Should-BeFalse
                    $getTargetResourceResult.KeepAlive | Should-Be 0
                    $getTargetResourceResult.PipeName | Should-BeFalsy
                    $getTargetResourceResult.HasMultiIPAddresses | Should-BeFalse
                }
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the desired protocol is TCP/IP' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                    return @{
                        IsEnabled           = $true
                        HasMultiIPAddresses = $true
                        ProtocolProperties  = @{
                            ListenOnAllIPs = @{
                                Value = $true
                            }
                            KeepAlive      = @{
                                Value = 30000
                            }
                        }
                    }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'TcpIp'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.InstanceName | Should-Be $mockInstanceName
                    $getTargetResourceResult.ProtocolName | Should-Be 'TcpIp'
                    # Use the helper function from inside the module (DscResource.Common).
                    $getTargetResourceResult.ServerName | Should-Be (Get-ComputerName)
                    $getTargetResourceResult.SuppressRestart | Should-BeFalse
                    $getTargetResourceResult.RestartTimeout | Should-Be 120
                    $getTargetResourceResult.Enabled | Should-BeTrue
                    $getTargetResourceResult.ListenOnAllIpAddresses | Should-BeTrue
                    $getTargetResourceResult.KeepAlive | Should-Be 30000
                    $getTargetResourceResult.PipeName | Should-BeFalsy
                    $getTargetResourceResult.HasMultiIPAddresses | Should-BeTrue
                }
            }
        }

        Context 'When the desired protocol is Named Pipes' {
            BeforeAll {
                $mockPipeName = '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query'

                Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                    return @{
                        IsEnabled           = $true
                        HasMultiIPAddresses = $false
                        ProtocolProperties  = @{
                            PipeName = @{
                                Value = $mockPipeName
                            }
                        }
                    }
                }
            }

            It 'Should return the correct values' {
                $inModuleScopeParameters = @{
                    MockPipeName = $mockPipeName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'NamedPipes'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.InstanceName | Should-Be $mockInstanceName
                    $getTargetResourceResult.ProtocolName | Should-Be 'NamedPipes'
                    # Use the helper function from inside the module (DscResource.Common).
                    $getTargetResourceResult.ServerName | Should-Be (Get-ComputerName)
                    $getTargetResourceResult.SuppressRestart | Should-BeFalse
                    $getTargetResourceResult.RestartTimeout | Should-Be 120
                    $getTargetResourceResult.Enabled | Should-BeTrue
                    $getTargetResourceResult.ListenOnAllIpAddresses | Should-BeFalse
                    $getTargetResourceResult.KeepAlive | Should-Be 0
                    $getTargetResourceResult.PipeName | Should-Be $MockPipeName
                    $getTargetResourceResult.HasMultiIPAddresses | Should-BeFalse
                }
            }
        }

        Context 'When the desired protocol is Shared Memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                    return @{
                        IsEnabled           = $true
                        HasMultiIPAddresses = $false
                        ProtocolProperties  = @{ }
                    }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'SharedMemory'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.InstanceName | Should-Be $mockInstanceName
                    $getTargetResourceResult.ProtocolName | Should-Be 'SharedMemory'
                    # Use the helper function from inside the module (DscResource.Common).
                    $getTargetResourceResult.ServerName | Should-Be (Get-ComputerName)
                    $getTargetResourceResult.SuppressRestart | Should-BeFalse
                    $getTargetResourceResult.RestartTimeout | Should-Be 120
                    $getTargetResourceResult.Enabled | Should-BeTrue
                    $getTargetResourceResult.ListenOnAllIpAddresses | Should-BeFalse
                    $getTargetResourceResult.KeepAlive | Should-Be 0
                    $getTargetResourceResult.PipeName | Should-BeFalsy
                    $getTargetResourceResult.HasMultiIPAddresses | Should-BeFalse
                }
            }
        }

        Context 'When the restart service is requested' {
            BeforeAll {
                Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                    return @{
                        IsEnabled           = $true
                        HasMultiIPAddresses = $false
                        ProtocolProperties  = @{ }
                    }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getTargetResourceParameters = @{
                        InstanceName    = $mockInstanceName
                        ProtocolName    = 'SharedMemory'
                        SuppressRestart = $true
                        RestartTimeout  = 300
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.InstanceName | Should-Be $mockInstanceName
                    $getTargetResourceResult.ProtocolName | Should-Be 'SharedMemory'
                    $getTargetResourceResult.SuppressRestart | Should-BeTrue
                    $getTargetResourceResult.RestartTimeout | Should-Be 300
                }
            }
        }
    }
}


Describe 'SqlProtocol\Test-TargetResource' -Tag 'Test' {
    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Compare-TargetResourceState -MockWith {
                return @(
                    @{
                        ParameterName  = 'Enabled'
                        InDesiredState = $true
                    }
                )
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName = 'DSCTEST'
                    ProtocolName = 'SharedMemory'
                }

                $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters
                $testTargetResourceResult | Should-BeTrue
            }

            Should-Invoke -CommandName Compare-TargetResourceState -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Compare-TargetResourceState -MockWith {
                return @(
                    @{
                        ParameterName  = 'Enabled'
                        InDesiredState = $false
                    }
                )
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName = 'DSCTEST'
                    ProtocolName = 'SharedMemory'
                }

                $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters
                $testTargetResourceResult | Should-BeFalse
            }

            Should-Invoke -CommandName Compare-TargetResourceState -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlProtocol\Compare-TargetResourceState' -Tag 'Compare' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockInstanceName = 'DSCTEST'
        }
    }

    Context 'When passing wrong set of parameters for either TCP/IP or Named Pipes' {
        It 'Should throw the an exception when passing both ListenOnAllIpAddresses and PipeName' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName           = $mockInstanceName
                    ProtocolName           = 'TcpIp'
                    Enabled                = $true
                    ListenOnAllIpAddresses = $false
                    PipeName               = 'any pipe name'
                }

                $null = { Compare-ResourcePropertyState @testTargetResourceParameters } | Should-Throw
            }
        }

        It 'Should throw the an exception when passing both KeepAlive and PipeName' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName = $mockInstanceName
                    ProtocolName = 'TcpIp'
                    Enabled      = $true
                    KeepAlive    = 30000
                    PipeName     = 'any pipe name'
                }

                $null = { Compare-ResourcePropertyState @testTargetResourceParameters } | Should-Throw
            }
        }
    }

    Context 'When passing wrong set of parameters for Shared Memory' {
        It 'Should throw the an exception when passing PipeName' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName = $mockInstanceName
                    ProtocolName = 'SharedMemory'
                    Enabled      = $true
                    PipeName     = 'any pipe name'
                }

                $null = { Compare-ResourcePropertyState @testTargetResourceParameters } | Should-Throw
            }
        }

        It 'Should throw the an exception when passing KeepAlive' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName = $mockInstanceName
                    ProtocolName = 'SharedMemory'
                    Enabled      = $true
                    KeepAlive    = 30000
                }

                $null = { Compare-ResourcePropertyState @testTargetResourceParameters } | Should-Throw
            }
        }

        It 'Should throw the an exception when passing ListenOnAllIpAddresses' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testTargetResourceParameters = @{
                    InstanceName           = $mockInstanceName
                    ProtocolName           = 'SharedMemory'
                    Enabled                = $true
                    ListenOnAllIpAddresses = $true
                }

                $null = { Compare-ResourcePropertyState @testTargetResourceParameters } | Should-Throw
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the desired protocol is TCP/IP' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName           = $mockInstanceName
                        ProtocolName           = 'TcpIp'
                        Enabled                = $true
                        KeepAlive              = 30000
                        ListenOnAllIpAddresses = $true
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $compareTargetResourceParameters = @{
                        InstanceName           = $mockInstanceName
                        ProtocolName           = 'TcpIp'
                        Enabled                = $true
                        KeepAlive              = 30000
                        ListenOnAllIpAddresses = $true
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 3

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeTrue
                    $comparedReturnValue.InDesiredState | Should-BeTrue

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'ListenOnAllIpAddresses' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeTrue
                    $comparedReturnValue.InDesiredState | Should-BeTrue

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'KeepAlive' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-Be 30000
                    $comparedReturnValue.Actual | Should-Be 30000
                    $comparedReturnValue.InDesiredState | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the desired protocol is Named Pipes' {
            BeforeAll {
                $mockPipeName = '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query'

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'NamedPipes'
                        Enabled      = $true
                        PipeName     = $mockPipeName
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                $inModuleScopeParameters = @{
                    MockPipeName = $mockPipeName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $compareTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'NamedPipes'
                        Enabled      = $true
                        PipeName     = $MockPipeName
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 2

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeTrue
                    $comparedReturnValue.InDesiredState | Should-BeTrue

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'PipeName' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-Be $MockPipeName
                    $comparedReturnValue.Actual | Should-Be $MockPipeName
                    $comparedReturnValue.InDesiredState | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the desired protocol is Shared Memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'SharedMemory'
                        Enabled      = $true
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $compareTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'SharedMemory'
                        Enabled      = $true
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 1

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeTrue
                    $comparedReturnValue.InDesiredState | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the desired protocol is TCP/IP' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName           = $mockInstanceName
                        ProtocolName           = 'TcpIp'
                        Enabled                = $false
                        KeepAlive              = 30000
                        ListenOnAllIpAddresses = $false
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $compareTargetResourceParameters = @{
                        InstanceName           = $mockInstanceName
                        ProtocolName           = 'TcpIp'
                        Enabled                = $true
                        KeepAlive              = 50000
                        ListenOnAllIpAddresses = $true
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 3

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeFalse
                    $comparedReturnValue.InDesiredState | Should-BeFalse

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'ListenOnAllIpAddresses' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeFalse
                    $comparedReturnValue.InDesiredState | Should-BeFalse

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'KeepAlive' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-Be 50000
                    $comparedReturnValue.Actual | Should-Be 30000
                    $comparedReturnValue.InDesiredState | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the desired protocol is Named Pipes' {
            BeforeAll {
                $mockPipeName = '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query'

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'NamedPipes'
                        Enabled      = $false
                        PipeName     = $mockPipeName
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                $inModuleScopeParameters = @{
                    MockPipeName = $mockPipeName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockExpectedPipeName = '\\.\pipe\$$\CLU01A\MSSQL$SQL2014\sql\query'

                    $compareTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'NamedPipes'
                        Enabled      = $true
                        PipeName     = $mockExpectedPipeName
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 2

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeFalse
                    $comparedReturnValue.InDesiredState | Should-BeFalse

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'PipeName' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-Be $mockExpectedPipeName
                    $comparedReturnValue.Actual | Should-Be $MockPipeName
                    $comparedReturnValue.InDesiredState | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the desired protocol is Shared Memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'SharedMemory'
                        Enabled      = $false
                    }
                }
            }

            It 'Should return the correct metadata for each protocol property' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $compareTargetResourceParameters = @{
                        InstanceName = $mockInstanceName
                        ProtocolName = 'SharedMemory'
                        Enabled      = $true
                    }

                    $compareTargetResourceStateResult = Compare-TargetResourceState @compareTargetResourceParameters
                    $compareTargetResourceStateResult | Should-BeCollection -Count 1

                    $comparedReturnValue = $compareTargetResourceStateResult.Where( { $_.ParameterName -eq 'Enabled' })
                    $comparedReturnValue | Should-BeTruthy
                    $comparedReturnValue.Expected | Should-BeTrue
                    $comparedReturnValue.Actual | Should-BeFalse
                    $comparedReturnValue.InDesiredState | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlProtocol\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockInstanceName = 'DSCTEST'
        }
    }

    Context 'When the SQL Server instance does not exist' {
        BeforeAll {
            Mock -CommandName Compare-TargetResourceState -MockWith {
                return @(
                    @{
                        InDesiredState = $false
                    }
                )
            }

            Mock -CommandName Get-SqlDscServerProtocol
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorRecord = Get-InvalidOperationRecord -Message $script:localizedData.FailedToGetSqlServerProtocol

                $setTargetResourceParameters = @{
                    InstanceName = $mockInstanceName
                    ProtocolName = 'SharedMemory'
                }

                $null = { Set-TargetResource @setTargetResourceParameters } |
                    Should-Throw -ExceptionMessage $mockErrorRecord.Exception.Message
            }
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Compare-TargetResourceState -MockWith {
                return @(
                    @{
                        InDesiredState = $true
                    }
                )
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $setTargetResourceParameters = @{
                    InstanceName = $mockInstanceName
                    ProtocolName = 'SharedMemory'
                    Enabled      = $true
                }

                $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Compare-TargetResourceState -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the desired protocol is TCP/IP' {
            Context 'When enabling and setting all the protocol properties' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                            @{
                                ParameterName  = 'ListenOnAllIpAddresses'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                            @{
                                ParameterName  = 'KeepAlive'
                                Actual         = 30000
                                Expected       = 50000
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    ListenOnAllIPs = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value $false -PassThru -Force
                                    KeepAlive  = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value 30000 -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                # This is used to verify so that method Alter() is actually called or not.
                                InModuleScope -ScriptBlock {
                                    $script:wasMethodAlterCalled = $true
                                }
                            } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName           = $mockInstanceName
                            ProtocolName           = 'TcpIp'
                            ListenOnAllIpAddresses = $true
                            KeepAlive              = 50000
                            Enabled                = $true
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When enabling the protocol and leaving the rest of the properties to their default value' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    ListenOnAllIPs = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value $false -PassThru -Force
                                    KeepAlive  = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value 30000 -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                # This is used to verify so that method Alter() is actually called or not.
                                InModuleScope -ScriptBlock {
                                    $script:wasMethodAlterCalled = $true
                                }
                            } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName = $mockInstanceName
                            ProtocolName = 'TcpIp'
                            Enabled      = $true
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When disabling the protocol and leaving the rest of the properties to their default value' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $true
                                Expected       = $false
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $true -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    ListenOnAllIPs = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value $false -PassThru -Force
                                    KeepAlive = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value 30000 -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                # This is used to verify so that method Alter() is actually called or not.
                                InModuleScope -ScriptBlock {
                                    $script:wasMethodAlterCalled = $true
                                }
                            } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName = $mockInstanceName
                            ProtocolName = 'TcpIp'
                            Enabled      = $false
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When setting the individual protocol properties regardless if the protocol is enabled or disabled' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'ListenOnAllIpAddresses'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                            @{
                                ParameterName  = 'KeepAlive'
                                Actual         = 30000
                                Expected       = 50000
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    ListenOnAllIPs = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value $false -PassThru -Force
                                    KeepAlive  = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value 30000 -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                # This is used to verify so that method Alter() is actually called or not.
                                InModuleScope -ScriptBlock {
                                    $script:wasMethodAlterCalled = $true
                                }
                            } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and _not_ restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName           = $mockInstanceName
                            ProtocolName           = 'TcpIp'
                            ListenOnAllIpAddresses = $true
                            KeepAlive              = 50000
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
                }
            }

            Context 'When suppressing the restart' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Write-Warning
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    ListenOnAllIPs = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value $false -PassThru -Force
                                    KeepAlive  = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value 30000 -PassThru -Force
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                # This is used to verify so that method Alter() is actually called or not.
                                InModuleScope -ScriptBlock {
                                    $script:wasMethodAlterCalled = $true
                                }
                            } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should not restart the SQL Server service but instead write a warning message' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName    = $mockInstanceName
                            ProtocolName    = 'TcpIp'
                            Enabled         = $true
                            SuppressRestart = $true
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
                    Should-Invoke -CommandName Write-Warning -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the desired protocol is Named Pipes' {
            Context 'When enabling and setting all the protocol properties' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                            @{
                                ParameterName  = 'PipeName'
                                Actual         = '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query'
                                Expected       = '\\.\pipe\$$\CLU01A\MSSQL$SQL2014\sql\query'
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    PipeName = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                    # This is used to verify so that method Alter() is actually called or not.
                                    InModuleScope -ScriptBlock {
                                        $script:wasMethodAlterCalled = $true
                                    }
                                } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName = $mockInstanceName
                            ProtocolName = 'NamedPipes'
                            PipeName     = '\\.\pipe\$$\CLU01A\MSSQL$SQL2014\sql\query'
                            Enabled      = $true
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When enabling the protocol and leaving the rest of the properties to their default value' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'Enabled'
                                Actual         = $false
                                Expected       = $true
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    PipeName = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                    # This is used to verify so that method Alter() is actually called or not.
                                    InModuleScope -ScriptBlock {
                                        $script:wasMethodAlterCalled = $true
                                    }
                                } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName = $mockInstanceName
                            ProtocolName = 'NamedPipes'
                            Enabled      = $true
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When setting the individual protocol properties regardless if the protocol is enabled or disabled' {
                BeforeAll {
                    Mock -CommandName Restart-SqlService
                    Mock -CommandName Compare-TargetResourceState -MockWith {
                        return @(
                            @{
                                ParameterName  = 'PipeName'
                                Actual         = '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query'
                                Expected       = '\\.\pipe\$$\CLU01A\MSSQL$SQL2014\sql\query'
                                InDesiredState = $false
                            }
                        )
                    }

                    Mock -CommandName Get-SqlDscServerProtocol -MockWith {
                        return New-Object -TypeName PSObject |
                            Add-Member -MemberType NoteProperty -Name 'IsEnabled' -Value $false -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'ProtocolProperties' -Value {
                                return @{
                                    PipeName = New-Object -TypeName PSObject |
                                        Add-Member -MemberType NoteProperty -Name 'Value' -Value '\\.\pipe\$$\TESTCLU01A\MSSQL$SQL2014\sql\query' -PassThru -Force
                                    }
                                } -PassThru |
                                Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                    # This is used to verify so that method Alter() is actually called or not.
                                    InModuleScope -ScriptBlock {
                                        $script:wasMethodAlterCalled = $true
                                    }
                                } -PassThru -Force
                    }
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:wasMethodAlterCalled = $false
                    }
                }

                It 'Should set the desired values and _not_ restart the SQL Server service' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $setTargetResourceParameters = @{
                            InstanceName = $mockInstanceName
                            ProtocolName = 'NamedPipes'
                            PipeName     = '\\.\pipe\$$\CLU01A\MSSQL$SQL2014\sql\query'
                        }

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:wasMethodAlterCalled | Should-BeTrue
                    }

                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
                }
            }
        }
    }
}
