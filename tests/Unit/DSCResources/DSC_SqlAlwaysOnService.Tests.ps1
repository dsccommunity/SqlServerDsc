<#
    .SYNOPSIS
        Unit test for DSC_SqlAlwaysOnService DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAlwaysOnService'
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

Describe 'DSC_SqlAlwaysOnService command metadata' {
    Context 'When checking Get-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-TargetResource'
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
}

Describe 'SqlAlwaysOnService\Get-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                ServerName   = 'Server01'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When using a <MockTitleText>' -ForEach @(
            @{
                MockTitleText = 'default instance'
                MockInstanceName = 'MSSQLSERVER'
            }
            @{
                MockTitleText = 'named instance'
                MockInstanceName = 'NamedInstance'
            }
        ) {
            Context 'When HADR should be disabled' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName PSObject -Property @{
                            IsHadrEnabled = $false
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters['Ensure'] = 'Absent'
                        $script:mockGetTargetResourceParameters['InstanceName'] = $MockInstanceName
                    }
                }

                It 'Should return that HADR is disabled' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should return the correct values for other properties' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be $mockGetTargetResourceParameters.Ensure
                        $result.RestartTimeout | Should-BeTruthy
                    }
                }
            }

            Context 'When HADR should be enabled' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName PSObject -Property @{
                            IsHadrEnabled = $true
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockGetTargetResourceParameters['InstanceName'] = $MockInstanceName
                    }
                }

                It 'Should return that HADR is disabled' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Present'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should return the correct values for other properties' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be $mockGetTargetResourceParameters.Ensure
                        $result.RestartTimeout | Should-BeTruthy
                    }
                }
            }

            # This it regression test for issue #519.
            Context 'When Server.IsHadrEnabled returns $null' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        return New-Object -TypeName PSObject -Property @{
                            IsHadrEnabled = $null
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockGetTargetResourceParameters['InstanceName'] = $MockInstanceName
                    }
                }

                It 'Should not fail with an error message' {
                    # Regression test for issue #519
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = Get-TargetResource @mockGetTargetResourceParameters
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }

                It 'Should return that HADR is disabled' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        # Get the current state
                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }
        }
    }
}

Describe 'SqlAlwaysOnService\Test-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                ServerName   = 'Server01'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When using a <MockTitleText>' -ForEach @(
            @{
                MockTitleText = 'default instance'
                MockInstanceName = 'MSSQLSERVER'
            }
            @{
                MockTitleText = 'named instance'
                MockInstanceName = 'NamedInstance'
            }
        ) {
            Context 'When HADR is already disabled' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            InstanceName   = $MockInstanceName
                            Ensure         = 'Absent'
                            ServerName     = 'Server01'
                            RestartTimeout = 120
                        }
                    }
                }

                It 'Should return that HADR is disabled' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters['Ensure'] = 'Absent'
                        $script:mockTestTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When HADR is already enabled' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            InstanceName   = $MockInstanceName
                            Ensure         = 'Present'
                            ServerName     = 'Server01'
                            RestartTimeout = 120
                        }
                    }
                }

                It 'Should return that HADR is enabled' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockTestTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When using a <MockTitleText>' -ForEach @(
            @{
                MockTitleText = 'default instance'
                MockInstanceName = 'MSSQLSERVER'
            }
            @{
                MockTitleText = 'named instance'
                MockInstanceName = 'NamedInstance'
            }
        ) {
            Context 'When HADR should be disabled' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            InstanceName   = $MockInstanceName
                            Ensure         = 'Present'
                            ServerName     = 'Server01'
                            RestartTimeout = 120
                        }
                    }
                }

                It 'Should return that HADR is disabled' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters['Ensure'] = 'Absent'
                        $script:mockTestTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When HADR should be enabled' {
                BeforeAll {
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            InstanceName   = $MockInstanceName
                            Ensure         = 'Absent'
                            ServerName     = 'Server01'
                            RestartTimeout = 120
                        }
                    }
                }

                It 'Should return that HADR is enabled' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockTestTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockTestTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }
    }
}

Describe 'SqlAlwaysOnService\Set-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                ServerName   = 'Server01'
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
            Mock -CommandName Import-SqlDscPreferredModule
            Mock -CommandName Restart-SqlService
        }

        Context 'When using a <MockTitleText>' -ForEach @(
            @{
                MockTitleText = 'default instance'
                MockInstanceName = 'MSSQLSERVER'
            }
            @{
                MockTitleText = 'named instance'
                MockInstanceName = 'NamedInstance'
            }
        ) {
            Context 'When HADR should be disabled' {
                BeforeAll {
                    Mock -CommandName Disable-SqlAlwaysOn
                    Mock -CommandName Test-TargetResource -MockWith {
                        return $true
                    }
                }

                It 'Should call the correct mocks to disable HADR' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters['Ensure'] = 'Absent'
                        $script:mockSetTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $null = Set-TargetResource @mockSetTargetResourceParameters
                    }

                    Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Disable-SqlAlwaysOn -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When HADR should be enabled' {
                BeforeAll {
                    Mock -CommandName Enable-SqlAlwaysOn
                    Mock -CommandName Test-TargetResource -MockWith {
                        return $true
                    }
                }

                It 'Should call the correct mocks to enable HADR' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockSetTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $null = Set-TargetResource @mockSetTargetResourceParameters
                    }

                    Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Enable-SqlAlwaysOn -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
                }
            }

            Context 'When failing to change HADR' {
                BeforeAll {
                    Mock -CommandName Enable-SqlAlwaysOn
                    Mock -CommandName Test-TargetResource -MockWith {
                        return $false
                    }
                }

                It 'Should throw the correct error message' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSetTargetResourceParameters['Ensure'] = 'Present'
                        $script:mockSetTargetResourceParameters['InstanceName'] = $MockInstanceName

                        $mockErrorMessage = $script:localizedData.AlterAlwaysOnServiceFailed -f @(
                            'enabled',
                            $script:mockSetTargetResourceParameters.ServerName,
                            $script:mockSetTargetResourceParameters.InstanceName
                        )

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }
                }
            }
        }
    }
}
