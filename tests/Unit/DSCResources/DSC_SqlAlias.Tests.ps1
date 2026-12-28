<#
    .SYNOPSIS
        Unit test for DSC_SqlAlias DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAlias'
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

    # Inject a stub in the module scope to support testing cross-plattform
    InModuleScope -ScriptBlock {
        function script:Get-CimInstance
        {
            param
            (
                $ClassName
            )
        }
    }
}

Describe 'DSC_SqlAlias command metadata' {
    Context 'When checking Get-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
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

    Context 'When checking Test-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Protocol'
                MockExpectedValues = @('TCP', 'NP')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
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

    Context 'When checking Set-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Protocol'
                MockExpectedValues = @('TCP', 'NP')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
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

Describe 'SqlAlias\Get-TargetResource' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\MSSQLServer\Client\ConnectTo'
        $mockRegistryPathWow6432Node = 'HKLM:\SOFTWARE\Wow6432Node\Microsoft\MSSQLServer\Client\ConnectTo'

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Name = 'MyAlias'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When <OSArchitecture> node is using TCP' -ForEach @(
            @{
                OSArchitecture = '64-bit'
            }
            @{
                OSArchitecture = '32-bit'
            }
        ) {
            BeforeAll {
                # Mocking OSArchitecture
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName 'Object' |
                        Add-Member -MemberType NoteProperty -Name 'OSArchitecture' -Value $OSArchitecture -PassThru -Force
                } -ParameterFilter { $ClassName -eq 'win32_OperatingSystem' }
            }

            Context 'When the alias that using a specific TCP port already exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return @{
                            'MyAlias' = 'DBMSSOCN,SqlNode.company.local,1433'
                        }
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return @{
                            'MyAlias' = 'DBMSSOCN,SqlNode.company.local,1433'
                        }
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Present'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-Be 'SqlNode.company.local'
                        $result.Protocol | Should-Be 'TCP'
                        $result.TcpPort | Should-Be 1433
                        $result.UseDynamicTcpPort | Should-BeFalse
                        $result.PipeName | Should-Be ''
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias that using a specific TCP port does not exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return $null
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return $null
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockGetTargetResourceParameters.Name = 'UnknownAlias'

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-BeFalsy
                        $result.Protocol | Should-Be ''
                        $result.TcpPort | Should-Be 0
                        $result.UseDynamicTcpPort | Should-BeFalse
                        $result.PipeName | Should-Be ''
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias that using dynamic TCP port already exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return @{
                            'MyAlias' = 'DBMSSOCN,SqlNode.company.local'
                        }
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return @{
                            'MyAlias' = 'DBMSSOCN,SqlNode.company.local'
                        }
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Present'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-Be 'SqlNode.company.local'
                        $result.Protocol | Should-Be 'TCP'
                        $result.TcpPort | Should-Be 0
                        $result.UseDynamicTcpPort | Should-BeTrue
                        $result.PipeName | Should-Be ''
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias that using dynamic TCP port does not exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return $null
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return $null
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockGetTargetResourceParameters.Name = 'UnknownAlias'

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-BeFalsy
                        $result.Protocol | Should-Be ''
                        $result.TcpPort | Should-Be 0
                        $result.UseDynamicTcpPort | Should-BeFalse
                        $result.PipeName | Should-Be ''
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }
        }

        Context 'When <OSArchitecture> node is using Named Pipes' -ForEach @(
            @{
                OSArchitecture = '64-bit'
            }
            @{
                OSArchitecture = '32-bit'
            }
        ) {
            BeforeAll {
                # Mocking OSArchitecture
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName 'Object' |
                        Add-Member -MemberType NoteProperty -Name 'OSArchitecture' -Value $OSArchitecture -PassThru -Force
                } -ParameterFilter { $ClassName -eq 'win32_OperatingSystem' }
            }

            Context 'When the alias that using a specific TCP port already exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return @{
                            'MyAlias' = 'DBNMPNTW,\\SqlNode\PIPE\sql\query'
                        }
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return @{
                            'MyAlias' = 'DBNMPNTW,\\SqlNode\PIPE\sql\query'
                        }
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Present'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-BeFalsy
                        $result.Protocol | Should-Be 'NP'
                        $result.TcpPort | Should-Be 0
                        $result.UseDynamicTcpPort | Should-BeFalse
                        $result.PipeName | Should-Be '\\SqlNode\PIPE\sql\query'
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias does not exist' {
                BeforeAll {
                    # Mocking for protocol TCP
                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                        return $null
                    }

                    Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                        return $null
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockGetTargetResourceParameters.Name = 'UnknownAlias'

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.ServerName | Should-BeFalsy
                        $result.Protocol | Should-Be ''
                        $result.TcpPort | Should-Be 0
                        $result.UseDynamicTcpPort | Should-BeFalse
                        $result.PipeName | Should-Be ''
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }
        }

        Context 'When the registry key under Wow6432Node differ from the one at the regular path' {
            BeforeAll {
                # Mocking OSArchitecture
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName 'Object' |
                        Add-Member -MemberType NoteProperty -Name 'OSArchitecture' -Value '64-bit' -PassThru -Force
                } -ParameterFilter { $ClassName -eq 'win32_OperatingSystem' }

                # Mocking for protocol TCP
                Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                    return @{
                        'MyAlias' = 'DBNMPNTW,\\SqlNode\PIPE\sql\query'
                    }
                }

                Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                    return $null
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Absent'
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.ServerName | Should-BeFalsy
                    $result.Protocol | Should-Be ''
                    $result.TcpPort | Should-Be 0
                    $result.UseDynamicTcpPort | Should-BeFalse
                    $result.PipeName | Should-Be ''
                }
            }

            It 'Should call the correct mocks' {
                Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                    $ClassName -eq 'win32_OperatingSystem'
                } -Scope Context -Times 1

                Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                    $Path -eq $mockRegistryPath
                } -Scope Context -Times 1

                Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                    $Path -eq $mockRegistryPathWow6432Node
                } -Scope Context -Times 1
            }
        }

        Context 'When the registry key exist but does not have any value' {
            BeforeAll {
                # Mocking OSArchitecture
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName 'Object' |
                        Add-Member -MemberType NoteProperty -Name 'OSArchitecture' -Value '64-bit' -PassThru -Force
                } -ParameterFilter { $ClassName -eq 'win32_OperatingSystem' }

                # Mocking for protocol TCP
                Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPath } -MockWith {
                    return @{
                        'MyAlias' = ''
                    }
                }

                Mock -CommandName Get-ItemProperty -ParameterFilter { $Path -eq $mockRegistryPathWow6432Node } -MockWith {
                    return @{
                        'MyAlias' = ''
                    }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Absent'
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.ServerName | Should-BeFalsy
                    $result.Protocol | Should-Be ''
                    $result.TcpPort | Should-Be 0
                    $result.UseDynamicTcpPort | Should-BeFalse
                    $result.PipeName | Should-Be ''
                }
            }

            It 'Should call the correct mocks' {
                Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                    $ClassName -eq 'win32_OperatingSystem'
                } -Scope Context -Times 1

                Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                    $Path -eq $mockRegistryPath
                } -Scope Context -Times 1

                Should-Invoke -CommandName Get-ItemProperty -Exactly -ParameterFilter {
                    $Path -eq $mockRegistryPathWow6432Node
                } -Scope Context -Times 1
            }
        }
    }
}

Describe 'SqlAlias\Test-TargetResource' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\MSSQLServer\Client\ConnectTo'
        $mockRegistryPathWow6432Node = 'HKLM:\SOFTWARE\Wow6432Node\Microsoft\MSSQLServer\Client\ConnectTo'

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Name = 'MyAlias'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When node is using TCP' {
            Context 'When the alias that using a specific TCP port already exist' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 1433
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.TcpPort = 1433
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias that using dynamic TCP port already exist' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 0
                            UseDynamicTcpPort = $true
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $true
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias should not exist' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Absent'
                            Name              = 'MyAlias'
                            ServerName        = ''
                            Protocol          = ''
                            TcpPort           = 0
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Ensure = 'Absent'
                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }
        }

        Context 'When node is using Named Pipes' {
            Context 'When the alias already exist' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'NP'
                            TcpPort           = 0
                            UseDynamicTcpPort = $false
                            PipeName          = '\\SqlNode.company.local\PIPE\sql\query'
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'NP'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $false
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When alias should not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure            = 'Present'
                        Name              = 'MyAlias'
                        ServerName        = 'SqlNode.company.local'
                        Protocol          = 'TCP'
                        TcpPort           = 1433
                        UseDynamicTcpPort = $false
                        PipeName          = ''
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockTestTargetResourceParameters.Ensure = 'Absent'
                    $script:mockTestTargetResourceParameters.Name = 'MyAlias'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }

            It 'Should call the correct mocks' {
                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
            }
        }

        Context 'When node should be using TCP' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure            = 'Absent'
                        Name              = 'MyAlias'
                        ServerName        = ''
                        Protocol          = ''
                        TcpPort           = 0
                        UseDynamicTcpPort = $false
                        PipeName          = ''
                    }
                }
            }

            Context 'When the alias that using a specific TCP port does not exist' {
                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.TcpPort = 1433
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias that using dynamic TCP port does not exist' {
                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $true
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias exist but has wrong port number' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 1433
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.TcpPort = 1500
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias already exist but does not use dynamic TCP port' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 1433
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $true
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias already exist but does not use static TCP port' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 0
                            UseDynamicTcpPort = $true
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.TcpPort = '1433'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $false
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias already exist but does not use TCP protocol' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'NP'
                            TcpPort           = 0
                            UseDynamicTcpPort = $false
                            PipeName          = '\\SqlNode.company.local\PIPE\sql\query'
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'TCP'
                        $script:mockTestTargetResourceParameters.TcpPort = '1433'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $false
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }
        }

        Context 'When node should be using Named Pipes' {
            Context 'When the alias does not exist' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Absent'
                            Name              = 'MyAlias'
                            ServerName        = ''
                            Protocol          = ''
                            TcpPort           = 0
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'NP'
                        $script:mockTestTargetResourceParameters.UseDynamicTcpPort = $false
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias already exist but has wrong server name' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'NP'
                            TcpPort           = 0
                            UseDynamicTcpPort = $false
                            PipeName          = '\\SqlNode.company.local\PIPE\sql\query'
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'NP'
                        $script:mockTestTargetResourceParameters.ServerName = 'NewSqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }

            Context 'When the alias already exist but does not use Named Pipes protocol' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            Name              = 'MyAlias'
                            ServerName        = 'SqlNode.company.local'
                            Protocol          = 'TCP'
                            TcpPort           = 1433
                            UseDynamicTcpPort = $false
                            PipeName          = ''
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters.Name = 'MyAlias'
                        $script:mockTestTargetResourceParameters.Protocol = 'NP'
                        $script:mockTestTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope Context -Times 1
                }
            }
        }
    }
}

Describe 'SqlAlias\Set-TargetResource' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\MSSQLServer\Client\ConnectTo'
        $mockRegistryPathWow6432Node = 'HKLM:\SOFTWARE\Wow6432Node\Microsoft\MSSQLServer\Client\ConnectTo'

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Name = 'MyAlias'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName New-Item
            Mock -CommandName Set-ItemProperty
            Mock -CommandName Remove-ItemProperty
            Mock -CommandName Test-Path -MockWith {
                return $false
            }
        }

        Context 'When <OSArchitecture> node is using TCP' -ForEach @(
            @{
                OSArchitecture = '64-bit'
            }
            @{
                OSArchitecture = '32-bit'
            }
        ) {
            BeforeAll {
                # Mocking OSArchitecture
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName 'Object' |
                        Add-Member -MemberType NoteProperty -Name 'OSArchitecture' -Value $OSArchitecture -PassThru -Force
                } -ParameterFilter { $ClassName -eq 'win32_OperatingSystem' }
            }

            Context 'When the alias should use static TCP port' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters.Name = 'MyAlias'
                        $script:mockSetTargetResourceParameters.Protocol = 'TCP'
                        $script:mockSetTargetResourceParameters.TcpPort = 1433
                        $script:mockSetTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Remove-ItemProperty -Exactly -Scope Context -Times 0

                    Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias should use dynamic TCP port' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters.Name = 'MyAlias'
                        $script:mockSetTargetResourceParameters.Protocol = 'TCP'
                        $script:mockSetTargetResourceParameters.UseDynamicTcpPort = $true
                        $script:mockSetTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Remove-ItemProperty -Exactly -Scope Context -Times 0

                    Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias should use Named Pipes' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters.Name = 'MyAlias'
                        $script:mockSetTargetResourceParameters.Protocol = 'NP'
                        $script:mockSetTargetResourceParameters.ServerName = 'SqlNode.company.local'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1

                    Should-Invoke -CommandName Remove-ItemProperty -Exactly -Scope Context -Times 0

                    Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 1

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 1
                    }
                    else
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0
                    }
                }
            }

            Context 'When the alias should not exist' {
                BeforeAll {
                    # Override the mock above that return $false.
                    Mock -CommandName Test-Path -MockWith {
                        return $true
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters.Ensure = 'Absent'
                        $script:mockSetTargetResourceParameters.Name = 'MyAlias'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }
                }

                It 'Should call the correct mocks' {
                    Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                        $ClassName -eq 'win32_OperatingSystem'
                    } -Scope Context -Times 1


                    Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                        $Path -eq $mockRegistryPath
                    } -Scope Context -Times 0

                    if ($OSArchitecture -eq '64-bit')
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0

                        Should-Invoke -CommandName Remove-ItemProperty -Exactly -Scope Context -Times 2
                    }
                    else
                    {
                        Should-Invoke -CommandName Set-ItemProperty -Exactly -ParameterFilter {
                            $Path -eq $mockRegistryPathWow6432Node
                        } -Scope Context -Times 0

                        Should-Invoke -CommandName Remove-ItemProperty -Exactly -Scope Context -Times 1
                    }
                }
            }
        }
    }
}
