<#
    .SYNOPSIS
        Unit test for DSC_SqlAGListener DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAGListener'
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

Describe 'DSC_SqlAGListener command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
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

    Context 'When checking Get-SQLAlwaysOnAvailabilityGroupListener metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SQLAlwaysOnAvailabilityGroupListener').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlAGListener\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName      = 'MSSQLSERVER'
                ServerName        = 'localhost'
                Name              = 'AGListener'
                AvailabilityGroup = 'AG01'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }


    Context 'When the system is in the desired state' {
        Context 'When the listener is absent' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                }

                Mock -CommandName Test-ActiveNode -MockWith {
                    return $false
                }

                Mock -CommandName Get-SQLAlwaysOnAvailabilityGroupListener
            }

            It 'Should return the desired state as absent' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.AvailabilityGroup | Should-Be $mockGetTargetResourceParameters.AvailabilityGroup
                }
            }

            It 'Should not return any IP addresses' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.IpAddress | Should-BeFalsy
                }
            }

            It 'Should not return port' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Port | Should-Be 0
                }
            }

            It 'Should return that DHCP is not used' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.DHCP | Should-BeFalse
                }
            }

            It 'Should call the mock function Get-SQLAlwaysOnAvailabilityGroupListener' {
                InModuleScope -ScriptBlock {
                    $null = Get-TargetResource @mockGetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -Exactly -Scope It -Times 1
            }
        }

        Context 'When listener is present and not using DHCP' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                }

                Mock -CommandName Test-ActiveNode -MockWith {
                    return $false
                }

                Mock -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -MockWith {
                    return [PSCustomObject] @{
                        PortNumber                           = 5031
                        AvailabilityGroupListenerIPAddresses = [PSCustomObject] @{
                            IsDHCP     = $false
                            IPAddress  = '192.168.0.1'
                            SubnetMask = '255.255.255.0'
                        }
                    }
                }
            }

            It 'Should return the desired state as present' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.AvailabilityGroup | Should-Be $mockGetTargetResourceParameters.AvailabilityGroup
                }
            }

            It 'Should return correct IP address' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.IpAddress | Should-Be '192.168.0.1/255.255.255.0'
                }
            }

            It 'Should return correct port' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Port | Should-Be 5031
                }
            }

            It 'Should return that DHCP is not used' {
                $mockDynamicIsDhcp = $false

                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.DHCP | Should-BeFalse
                }
            }

            It 'Should return that it is not the active node' {
                InModuleScope -ScriptBlock {
                    $mockGetTargetResourceParameters.ProcessOnlyOnActiveNode = $true

                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ProcessOnlyOnActiveNode | Should-BeTrue
                    $result.IsActiveNode | Should-BeFalse
                }
            }

            It 'Should call the mock function Get-SQLAlwaysOnAvailabilityGroupListener' {
                InModuleScope -ScriptBlock {
                    $null = Get-TargetResource @mockGetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -Exactly -Scope It -Times 1
            }
        }

        Context 'When listener is present and using DHCP' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                }

                Mock -CommandName Test-ActiveNode -MockWith {
                    return $false
                }

                Mock -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -MockWith {
                    return [PSCustomObject] @{
                        PortNumber                           = 5031
                        AvailabilityGroupListenerIPAddresses = [PSCustomObject] @{
                            IsDHCP     = $true
                            IPAddress  = '192.168.0.1'
                            SubnetMask = '255.255.255.0'
                        }
                    }
                }
            }

            It 'Should return the desired state as present' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.AvailabilityGroup | Should-Be $mockGetTargetResourceParameters.AvailabilityGroup
                }
            }

            It 'Should return correct IP address' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.IpAddress | Should-Be '192.168.0.1/255.255.255.0'
                }
            }

            It 'Should return correct port' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Port | Should-Be 5031
                }
            }

            It 'Should return that DHCP is not used' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.DHCP | Should-BeTrue
                }
            }

            It 'Should call the mock function Get-SQLAlwaysOnAvailabilityGroupListener' {
                InModuleScope -ScriptBlock {
                    $null = Get-TargetResource @mockGetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -Exactly -Scope It -Times 1
            }
        }

        Context 'When listener does not have subnet mask' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                }

                Mock -CommandName Test-ActiveNode -MockWith {
                    return $false
                }

                Mock -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -MockWith {
                    return [PSCustomObject] @{
                        PortNumber                           = 5031
                        AvailabilityGroupListenerIPAddresses = [PSCustomObject] @{
                            IsDHCP     = $false
                            IPAddress  = '192.168.0.1'
                            SubnetMask = ''
                        }
                    }
                }
            }

            It 'Should return the desired state as present' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                    $result.AvailabilityGroup | Should-Be $mockGetTargetResourceParameters.AvailabilityGroup
                }
            }

            It 'Should return correct IP address' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.IpAddress | Should-Be '192.168.0.1'
                }
            }

            It 'Should return correct port' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Port | Should-Be 5031
                }
            }

            It 'Should return that DHCP is not used' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.DHCP | Should-BeFalse
                }
            }

            It 'Should call the mock function Get-SQLAlwaysOnAvailabilityGroupListener' {
                InModuleScope -ScriptBlock {
                    $null = Get-TargetResource @mockGetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -Exactly -Scope It -Times 1
            }
        }

        Context 'When listener is present but SMO returns -1 as the port number' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                }

                Mock -CommandName Test-ActiveNode -MockWith {
                    return $false
                }

                Mock -CommandName Get-SQLAlwaysOnAvailabilityGroupListener -MockWith {
                    return [PSCustomObject] @{
                        PortNumber                           = -1
                        AvailabilityGroupListenerIPAddresses = [PSCustomObject] @{
                            IsDHCP     = $false
                            IPAddress  = '192.168.0.1'
                            SubnetMask = '255.255.255.0'
                        }
                    }
                }
            }

            It 'Should return the desired state as present' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return the port as 0' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.Port | Should-Be 0
                }
            }

            It 'Should return correct IP address' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.IpAddress | Should-Be '192.168.0.1/255.255.255.0'
                }
            }
        }
    }

    <#
        Calls the real helper function Get-SQLAlwaysOnAvailabilityGroupListener,
        which uses [System.Security.Principal.WindowsIdentity], so this can only
        run on Windows.
    #>
    Context 'When the availability group does not exist' -Skip:($IsLinux -or $IsMacOS) {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            }

            Mock -CommandName Test-ActiveNode -MockWith {
                return $true
            }
        }

        It 'Should return the desired state as absent' {
            InModuleScope -ScriptBlock {
                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.Ensure | Should-Be 'Absent'
                $result.Port | Should-Be 0
                $result.IpAddress | Should-BeNull
                $result.DHCP | Should-BeFalse
            }
        }
    }
}

Describe 'SqlAGListener\Test-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName      = 'MSSQLSERVER'
                ServerName        = 'localhost'
                Name              = 'AGListener'
                AvailabilityGroup = 'AG01'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the listener does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the listener does exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property <MockPropertyName> is in desired state' -ForEach @(
            @{
                MockPropertyName  = 'IpAddress'
                MockExpectedValue = '192.168.10.45/255.255.252.0'
                MockActualValue   = '192.168.10.45/255.255.252.0'
            }
            @{
                MockPropertyName  = 'Port'
                MockExpectedValue = '5031'
                MockActualValue   = '5031'
            }
            @{
                MockPropertyName  = 'DHCP'
                MockExpectedValue = $false
                MockActualValue   = $false
            }
            @{
                MockPropertyName  = 'DHCP'
                MockExpectedValue = $true
                MockActualValue   = $true
            }
        ) {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure            = 'Present'
                        $MockPropertyName = $MockActualValue
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $mockTestTargetResourceParameters.$MockPropertyName = $MockExpectedValue

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the listener does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the listener does exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When using static IP address' {
            Context 'When the property <MockPropertyName> is not in desired state' -ForEach @(
                @{
                    MockPropertyName  = 'IpAddress'
                    MockExpectedValue = '192.168.10.45/255.255.252.0'
                    MockActualValue   = '192.168.10.45/255.255.255.0'
                }
                @{
                    MockPropertyName  = 'Port'
                    MockExpectedValue = '5031'
                    MockActualValue   = '5030'
                }
                @{
                    MockPropertyName  = 'DHCP'
                    MockExpectedValue = $false
                    MockActualValue   = $true
                }
            ) {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            $MockPropertyName = $MockActualValue
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $mockTestTargetResourceParameters.$MockPropertyName = $MockExpectedValue

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When static IP address is desired but current state is using DHCP' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            IpAddress = '192.168.0.1'
                            DHCP      = $true
                        }
                    }
                }

                Context 'When using default value for DHCP' {
                    It 'Should return $false' {
                        InModuleScope -ScriptBlock {
                            $mockTestTargetResourceParameters.IpAddress = '192.168.0.1'

                            $result = Test-TargetResource @mockTestTargetResourceParameters

                            $result | Should-BeFalse
                        }

                        Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    }
                }

                Context 'When specifying a value for DHCP' {
                    It 'Should return $false' {
                        InModuleScope -ScriptBlock {
                            $mockTestTargetResourceParameters.IpAddress = '192.168.0.1'
                            $mockTestTargetResourceParameters.DHCP = $false

                            $result = Test-TargetResource @mockTestTargetResourceParameters

                            $result | Should-BeFalse
                        }

                        Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    }
                }
            }
        }

        Context 'When using DHCP' {
            Context 'When the property <MockPropertyName> is not in desired state' -ForEach @(
                @{
                    MockPropertyName  = 'DHCP'
                    MockExpectedValue = $true
                    MockActualValue   = $false
                }
            ) {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure            = 'Present'
                            $MockPropertyName = $MockActualValue
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $mockTestTargetResourceParameters.$MockPropertyName = $MockExpectedValue

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When DHCP is desired but current state is using static IP address' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            IpAddress = '192.168.0.1'
                            DHCP      = $false
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $mockTestTargetResourceParameters.DHCP = $true

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When enforcing the state shall happen only when the node is the active node' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Ensure       = 'Present'
                        IpAddress    = '192.168.0.1'
                        DHCP         = $false
                        IsActiveNode = $false
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters.DHCP = $true
                    $mockTestTargetResourceParameters.ProcessOnlyOnActiveNode = $true

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    <#
        Calls the real helper function Get-SQLAlwaysOnAvailabilityGroupListener,
        which uses [System.Security.Principal.WindowsIdentity], so this can only
        run on Windows.
    #>
    Context 'When the availability group does not exist' -Skip:($IsLinux -or $IsMacOS) {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                return New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            }

            Mock -CommandName Test-ActiveNode -MockWith {
                return $true
            }
        }

        It 'Should return $false when the listener should be present' {
            InModuleScope -ScriptBlock {
                $mockTestTargetResourceParameters.Ensure = 'Present'

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeFalse
            }
        }

        It 'Should return $true when the listener should be absent' {
            InModuleScope -ScriptBlock {
                $mockTestTargetResourceParameters.Ensure = 'Absent'

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeTrue
            }
        }
    }
}

Describe 'SqlAGListener\Set-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName      = 'MSSQLSERVER'
                ServerName        = 'localhost'
                Name              = 'AGListener'
                AvailabilityGroup = 'AG01'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the listener does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $mockSetTargetResourceParameters.Ensure = 'Absent'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the listener does exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Object |
                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                            return @(
                                @{
                                    'AG01' = New-Object -TypeName Object |
                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                            @(
                                                @{
                                                    AGListener = New-Object -TypeName Object |
                                                        Add-Member -MemberType 'NoteProperty' -Name 'PortNumber' -Value 5031 -PassThru |
                                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListenerIPAddresses' -Value {
                                                            return @(
                                                                # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddressCollection
                                                        (New-Object -TypeName Object | # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddress
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'IsDHCP' -Value $true -PassThru |
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'IPAddress' -Value '192.168.0.1' -PassThru |
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'SubnetMask' -Value '255.255.255.0' -PassThru
                                                        )
                                                                )
                                                            } -PassThru -Force
                                                        }
                                                    )
                                                } -PassThru -Force
                                            }
                                        )
                                    } -PassThru -Force
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property <MockPropertyName> is in desired state' -ForEach @(
            @{
                MockPropertyName  = 'IpAddress'
                MockExpectedValue = '192.168.10.45/255.255.252.0'
            }
            @{
                MockPropertyName  = 'Port'
                MockExpectedValue = '5031'
            }
            @{
                MockPropertyName  = 'DHCP'
                MockExpectedValue = $false
            }
            @{
                MockPropertyName  = 'DHCP'
                MockExpectedValue = $true
            }
        ) {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure            = 'Present'
                        $MockPropertyName = $MockExpectedValue
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    if ($MockPropertyName -eq 'DHCP')
                    {
                        $MockDynamicDhcpValue = $MockExpectedValue
                    }
                    else
                    {
                        $MockDynamicDhcpValue = $false
                    }

                    return New-Object -TypeName Object |
                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                            return @(
                                @{
                                    AG01 = New-Object -TypeName Object |
                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                            @(
                                                @{
                                                    AGListener = New-Object -TypeName Object |
                                                        Add-Member -MemberType 'NoteProperty' -Name 'PortNumber' -Value 5031 -PassThru |
                                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListenerIPAddresses' -Value {
                                                            # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddressCollection
                                                            return @(
                                                        (New-Object -TypeName Object | # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddress
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'IsDHCP' -Value $MockDynamicDhcpValue -PassThru |
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'IPAddress' -Value '192.168.0.1' -PassThru |
                                                                    Add-Member -MemberType 'NoteProperty' -Name 'SubnetMask' -Value '255.255.252.0' -PassThru
                                                        )
                                                                )
                                                            } -PassThru -Force
                                                        }
                                                    )
                                                } -PassThru -Force
                                            }
                                        )
                                    } -PassThru -Force
                }
            }

            It 'Should return $true' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $mockSetTargetResourceParameters.$MockPropertyName = $MockExpectedValue

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When Connect-SQL does not return the correct availability group' {
            Context 'When adding a new listener' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Absent'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.AvailabilityGroup = 'UnknownAG'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupNotFound -f 'UnknownAG', 'MSSQLSERVER'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When modifying an existing listener' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Present'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.AvailabilityGroup = 'UnknownAG'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupNotFound -f 'UnknownAG', 'MSSQLSERVER'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When removing an existing listener' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Present'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.Ensure = 'Absent'
                        $mockSetTargetResourceParameters.AvailabilityGroup = 'UnknownAG'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupNotFound -f 'UnknownAG', 'MSSQLSERVER'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When Connect-SQL does not return the correct listener' {
            Context 'When modifying an existing listener' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Present'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object |
                                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                                return @(
                                                    @{
                                                        AGListener = New-Object -TypeName Object
                                                    }
                                                )
                                            } -PassThru -Force
                                        }
                                    )
                                } -PassThru -Force
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.Name = 'UnknownListener'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupListenerNotFound -f 'UnknownListener', 'AG01'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When removing an existing listener' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Present'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object |
                                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                                return @(
                                                    @{
                                                        AGListener = New-Object -TypeName Object
                                                    }
                                                )
                                            } -PassThru -Force
                                        }
                                    )
                                } -PassThru -Force
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.Ensure = 'Absent'
                        $mockSetTargetResourceParameters.Name = 'UnknownListener'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupListenerNotFound -f 'UnknownListener', 'AG01'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the listener does not exist' {
            Context 'When only using mandatory parameters' {
                BeforeAll {
                    Mock -CommandName New-SqlAvailabilityGroupListener
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Absent'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object |
                                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                                return @(
                                                    @{
                                                        AGListener = New-Object -TypeName Object
                                                    }
                                                )
                                            } -PassThru -Force
                                        }
                                    )
                                } -PassThru -Force
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SqlAvailabilityGroupListener -Exactly -Scope It -Times 1
                }
            }

            Context 'When using DHCP' {
                BeforeAll {
                    Mock -CommandName New-SqlAvailabilityGroupListener
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Absent'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.DHCP = $true
                        $mockSetTargetResourceParameters.IpAddress = '192.168.10.45/255.255.252.0'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SqlAvailabilityGroupListener -Exactly -ParameterFilter {
                        $DhcpSubnet -eq '192.168.10.45/255.255.252.0'
                    } -Scope It -Times 1
                }
            }

            Context 'When passing property Port' {
                BeforeAll {
                    Mock -CommandName New-SqlAvailabilityGroupListener
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Absent'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.Port = 5031

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SqlAvailabilityGroupListener -Exactly -ParameterFilter {
                        $Port -eq 5031
                    } -Scope It -Times 1
                }
            }

            Context 'When passing property IpAddress' {
                BeforeAll {
                    Mock -CommandName New-SqlAvailabilityGroupListener
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure = 'Absent'
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object
                                    }
                                )
                            } -PassThru -Force
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.IpAddress = '192.168.10.45/255.255.252.0'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SqlAvailabilityGroupListener -Exactly -ParameterFilter {
                        $StaticIp -eq '192.168.10.45/255.255.252.0'
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When the listener does exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Object |
                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                            return @(
                                @{
                                    AG01 = New-Object -TypeName Object |
                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                            # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddressCollection
                                            return @{
                                                AGListener = New-Object -TypeName Object |
                                                    Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                                                        InModuleScope -ScriptBlock {
                                                            $script:mockMethodDropWasRunCount += 1
                                                        }
                                                    } -PassThru -Force
                                                }
                                            } -PassThru -Force
                                        }
                                    )
                                } -PassThru -Force
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockMethodDropWasRunCount = 0
                }
            }

            It 'Should not throw and call the correct mocks and mocked method' {
                InModuleScope -ScriptBlock {
                    $mockSetTargetResourceParameters.Ensure = 'Absent'

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    $mockMethodDropWasRunCount | Should-Be 1
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property Port is not in desired state' {
            BeforeAll {
                Mock -CommandName Set-SqlAvailabilityGroupListener
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        Port   = 5031
                    }
                }

                Mock -CommandName Connect-SQL -MockWith {
                    return New-Object -TypeName Object |
                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                            return @(
                                @{
                                    AG01 = New-Object -TypeName Object |
                                        Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                            @(
                                                @{
                                                    AGListener = New-Object -TypeName Object |
                                                        Add-Member -MemberType 'NoteProperty' -Name 'PortNumber' -Value 5031 -PassThru -Force
                                                    }
                                                )
                                            } -PassThru -Force
                                        }
                                    )
                                } -PassThru -Force
                }
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    $mockSetTargetResourceParameters.Port = 5030

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Set-SqlAvailabilityGroupListener -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property IpAddress is not in desired state' {
            Context 'When there is a single IpAddress in the collection, and that is not in desired state' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            IpAddress = '192.168.0.1/255.255.252.0'
                        }
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.IpAddress = '192.168.10.45/255.255.255.0'

                        $mockErrorMessage = $script:localizedData.AvailabilityGroupListenerIPChangeError -f '192.168.10.45/255.255.255.0', '192.168.0.1/255.255.252.0'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When there two IpAddress in the collection, and one is not in desired state' {
                BeforeAll {
                    Mock -CommandName Add-SqlAvailabilityGroupListenerStaticIp
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            IpAddress = @(
                                '192.168.0.1/255.255.252.0'
                            )
                        }
                    }

                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                                return @(
                                    @{
                                        AG01 = New-Object -TypeName Object |
                                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                                @(
                                                    @{
                                                        AGListener = New-Object -TypeName Object |
                                                            Add-Member -MemberType 'NoteProperty' -Name 'PortNumber' -Value 5031 -PassThru |
                                                            Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListenerIPAddresses' -Value {
                                                                # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddressCollection
                                                                return @(
                                                            (New-Object -TypeName Object | # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddress
                                                                        Add-Member -MemberType 'NoteProperty' -Name 'IPAddress' -Value '192.168.0.1' -PassThru |
                                                                        Add-Member -MemberType 'NoteProperty' -Name 'SubnetMask' -Value '255.255.252.0' -PassThru -Force
                                                            )
                                                                    )
                                                                } -PassThru -Force
                                                            }
                                                        )
                                                    } -PassThru -Force
                                                }
                                            )
                                        } -PassThru -Force
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        $mockSetTargetResourceParameters.IpAddress = @(
                            '192.168.10.45/255.255.255.0'
                            '192.168.0.1/255.255.252.0'
                        )

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Add-SqlAvailabilityGroupListenerStaticIp -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the property DHCP is not in desired state' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        DHCP   = $false
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockSetTargetResourceParameters.DHCP = $true

                    $mockErrorMessage = $script:localizedData.AvailabilityGroupListenerDHCPChangeError -f $true, $false

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlAGListener\Get-SQLAlwaysOnAvailabilityGroupListener' -Skip:($IsLinux -or $IsMacOS) {
    BeforeAll {
        Mock -CommandName Connect-SQL -MockWith {
            return New-Object -TypeName Object |
                Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroups' -Value {
                    return @(
                        @{
                            AG01 = New-Object -TypeName Object |
                                Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListeners' -Value {
                                    @(
                                        @{
                                            AGListener = New-Object -TypeName Object |
                                                Add-Member -MemberType 'NoteProperty' -Name 'PortNumber' -Value 5031 -PassThru |
                                                Add-Member -MemberType 'ScriptProperty' -Name 'AvailabilityGroupListenerIPAddresses' -Value {
                                                    return @(
                                                        # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddressCollection
                                                (New-Object -TypeName Object | # TypeName: Microsoft.SqlServer.Management.Smo.AvailabilityGroupListenerIPAddress
                                                            Add-Member -MemberType 'NoteProperty' -Name 'IsDHCP' -Value $true -PassThru |
                                                            Add-Member -MemberType 'NoteProperty' -Name 'IPAddress' -Value '192.168.0.1' -PassThru |
                                                            Add-Member -MemberType 'NoteProperty' -Name 'SubnetMask' -Value '255.255.255.0' -PassThru
                                                )
                                                        )
                                                    } -PassThru -Force
                                                }
                                            )
                                        } -PassThru -Force
                                    }
                                )
                            } -PassThru -Force
        }
    }

    Context 'When the Availability Group exist' {
        It 'Should return the correct values for each property' {
            InModuleScope -ScriptBlock {
                $mockGetSQLAlwaysOnAvailabilityGroupListenerParameters = @{
                    Name              = 'AGListener'
                    AvailabilityGroup = 'AG01'
                    InstanceName      = 'MSSQLSERVER'
                    ServerName        = 'localhost'
                }

                $result = Get-SQLAlwaysOnAvailabilityGroupListener @mockGetSQLAlwaysOnAvailabilityGroupListenerParameters

                $result.PortNumber | Should-Be 5031
                $result.AvailabilityGroupListenerIPAddresses.IsDHCP | Should-BeTrue
                $result.AvailabilityGroupListenerIPAddresses.IPAddress | Should-Be '192.168.0.1'
                $result.AvailabilityGroupListenerIPAddresses.SubnetMask | Should-Be '255.255.255.0'
            }
        }
    }

    Context 'When the Availability Group Listener does not exist' {
        It 'Should return the correct values for each property' {
            InModuleScope -ScriptBlock {
                $mockGetSQLAlwaysOnAvailabilityGroupListenerParameters = @{
                    Name              = 'UnknownListener'
                    AvailabilityGroup = 'AG01'
                    InstanceName      = 'MSSQLSERVER'
                    ServerName        = 'localhost'
                }

                $result = Get-SQLAlwaysOnAvailabilityGroupListener @mockGetSQLAlwaysOnAvailabilityGroupListenerParameters

                $result | Should-BeFalsy
            }
        }
    }

    Context 'When the Availability Group does not exist' {
        It 'Should return $null' {
            InModuleScope -ScriptBlock {
                $mockGetSQLAlwaysOnAvailabilityGroupListenerParameters = @{
                    Name              = 'AGListener'
                    AvailabilityGroup = 'UnknownAG'
                    InstanceName      = 'MSSQLSERVER'
                    ServerName        = 'localhost'
                }

                $result = Get-SQLAlwaysOnAvailabilityGroupListener @mockGetSQLAlwaysOnAvailabilityGroupListenerParameters

                $result | Should-BeNull
            }
        }
    }
}
