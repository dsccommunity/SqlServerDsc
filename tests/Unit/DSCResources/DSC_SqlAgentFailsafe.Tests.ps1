<#
    .SYNOPSIS
        Unit test for DSC_SqlAgentFailsafe DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAgentFailsafe'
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

Describe 'DSC_SqlAgentFailsafe command metadata' {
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
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'NotificationMethod'
                MockExpectedValues = @('None', 'NotifyEmail', 'Pager', 'NetSend', 'NotifyAll')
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
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'NotificationMethod'
                MockExpectedValues = @('None', 'NotifyEmail', 'Pager', 'NetSend', 'NotifyAll')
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

Describe 'DSC_SqlAgentFailsafe\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockServerName = 'localhost'
            $script:mockInstanceName = 'MSSQLSERVER'

            # Default parameters that are used for the It-blocks
            $script:mockDefaultParameters = @{
                InstanceName = $mockInstanceName
                ServerName   = $mockServerName
            }
        }

        $mockConnectSQL = {
            return @(
                (
                    New-Object -TypeName 'Object' |
                        Add-Member -MemberType 'ScriptProperty' -Name JobServer -Value {
                            return @(
                                (
                                    New-Object -TypeName 'Object' |
                                        Add-Member -MemberType 'ScriptProperty' -Name AlertSystem -Value {
                                            return ( New-Object -TypeName 'Object' |
                                                    Add-Member -MemberType 'NoteProperty' -Name 'FailSafeOperator' -Value 'FailsafeOp' -PassThru |
                                                    Add-Member -MemberType 'NoteProperty' -Name 'NotificationMethod' -Value 'NotifyEmail' -PassThru -Force
                                                )
                                            } -PassThru -Force
                                        )
                                    )
                        } -PassThru -Force
                )
            )
        }
    }

    Context 'When Connect-SQL returns nothing' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                return $null
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()
                $mockTestParameters.Name = 'FailsafeOp'

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.ConnectServerFailed -f $mockTestParameters.ServerName, $mockTestParameters.InstanceName
                )

                $null = { Get-TargetResource @mockTestParameters } |
                    Should-Throw -ExceptionMessage $mockErrorRecord.Exception.Message
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

            InModuleScope -ScriptBlock {
                $script:mockTestParameters = $mockDefaultParameters.Clone()
                $script:mockTestParameters.Name = 'DifferentOp'
            }
        }

        It 'Should return the state as absent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockTestParameters

                $result.Ensure | Should-Be 'Absent'
            }
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockTestParameters

                $result.ServerName | Should-Be $mockTestParameters.ServerName
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Should call the mock function Connect-SQL' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Get-TargetResource @mockTestParameters -ErrorAction 'Stop'

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is in the desired state for a sql agent failsafe operator' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

            InModuleScope -ScriptBlock {
                $script:mockTestParameters = $mockDefaultParameters.Clone()
                $script:mockTestParameters.Name = 'FailsafeOp'
            }
        }

        It 'Should return the state as present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0


                $result = Get-TargetResource @mockTestParameters

                $result.Ensure | Should-Be 'Present'
            }
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockTestParameters

                $result.ServerName | Should-Be $mockTestParameters.ServerName
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
                $result.Name | Should-Be $mockTestParameters.Name
                $result.NotificationMethod | Should-Be 'NotifyEmail'
            }
        }

        It 'Should call the mock function Connect-SQL' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Get-TargetResource @mockTestParameters -ErrorAction 'Stop'

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'DSC_SqlAgentFailsafe\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockServerName = 'localhost'
            $script:mockInstanceName = 'MSSQLSERVER'

            # Default parameters that are used for the It-blocks
            $script:mockDefaultParameters = @{
                InstanceName = $mockInstanceName
                ServerName   = $mockServerName
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When desired sql agent failsafe operator does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = $null
                        Ensure             = 'Absent'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = $null
                    }
                }
            }

            It 'Should return the state as false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'MissingFailsafe'
                    $mockTestParameters.NotificationMethod = 'NotifyEmail'
                    $mockTestParameters.Ensure = 'Present'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent failsafe operator exists but has the incorrect notification method' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = 'FailsafeOp'
                        Ensure             = 'Absent'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = 'NotifyEmail'
                    }
                }
            }

            It 'Should return the state as false ' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'FailsafeOp'
                    $mockTestParameters.Ensure = 'Present'
                    $mockTestParameters.NotificationMethod = 'Pager'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the failsafe operator should not exists' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = 'FailsafeOp'
                        Ensure             = 'Present'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = 'NotifyEmail'
                    }
                }
            }

            It 'Should return the state as false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'FailsafeOp'
                    $mockTestParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When desired sql agent failsafe operator exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = 'FailsafeOp'
                        Ensure             = 'Present'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = 'NotifyEmail'
                    }
                }
            }

            It 'Should return the state as true ' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'FailsafeOp'
                    $mockTestParameters.Ensure = 'Present'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent failsafe operator exists and has the correct notification method' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = 'FailsafeOp'
                        Ensure             = 'Present'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = 'NotifyEmail'
                    }
                }
            }

            It 'Should return the state as true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'FailsafeOp'
                    $mockTestParameters.Ensure = 'Present'
                    $mockTestParameters.NotificationMethod = 'NotifyEmail'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent failsafe operator does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name               = $null
                        Ensure             = 'Absent'
                        ServerName         = $ServerName
                        InstanceName       = $InstanceName
                        NotificationMethod = $null
                    }
                }
            }

            It 'Should return the state as true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestParameters = $mockDefaultParameters.Clone()
                    $mockTestParameters.Name = 'NotFailsafe'
                    $mockTestParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'DSC_SqlAgentFailsafe\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockServerName = 'localhost'
            $script:mockInstanceName = 'MSSQLSERVER'

            # Default parameters that are used for the It-blocks
            $script:mockDefaultParameters = @{
                InstanceName = $mockInstanceName
                ServerName   = $mockServerName
            }
        }

        $mockInvalidOperationForAlterMethod = $false

        # Mocked object for Connect-SQL.
        $mockConnectSQL = {
            return @(
                (
                    New-Object -TypeName 'Object' |
                        Add-Member -MemberType 'ScriptProperty' -Name JobServer -Value {
                            return @(
                                (
                                    New-Object -TypeName 'Object' |
                                        Add-Member -MemberType 'ScriptProperty' -Name AlertSystem -Value {
                                            return ( New-Object -TypeName 'Object' |
                                                    Add-Member -MemberType 'NoteProperty' -Name 'FailSafeOperator' -Value 'FailsafeOp' -PassThru |
                                                    Add-Member -MemberType 'NoteProperty' -Name 'NotificationMethod' -Value 'NotifyEmail' -PassThru |
                                                    Add-Member -MemberType ScriptMethod -Name Alter -Value {
                                                        if ($mockInvalidOperationForAlterMethod)
                                                        {
                                                            throw 'Mock Alter Method was called with invalid operation.'
                                                        }
                                                    } -PassThru -Force
                                                )
                                            } -PassThru -Force
                                        )
                                    )
                                } -PassThru -Force
                )
            )
        }
    }

    Context 'When Connect-SQL returns nothing' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                return $null
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()
                $mockTestParameters += @{
                    Name   = 'FailsafeOp'
                    Ensure = 'Present'
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.ConnectServerFailed -f $mockTestParameters.ServerName, $mockTestParameters.InstanceName
                )

                $null = { Set-TargetResource @mockTestParameters } |
                    Should-Throw -ExceptionMessage $mockErrorRecord.Exception.Message
            }
        }
    }

    Context 'When the system is not in the desired state and Ensure is set to Present' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
        }

        BeforeEach {
            $mockInvalidOperationForAlterMethod = $false
        }

        It 'Should not throw when adding the sql agent failsafe operator' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name   = 'Newfailsafe'
                    Ensure = 'Present'
                }

                $null = Set-TargetResource @mockTestParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should not throw when changing the severity' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name                = 'Newfailsafe'
                    Ensure              = 'Present'
                    NotificationMethod  = 'Pager'
                }

                $null = Set-TargetResource @mockTestParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should throw when notification method is not valid' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name                = 'Newfailsafe'
                    Ensure              = 'Present'
                    NotificationMethod  = 'Letter'
                }

                $null = { Set-TargetResource @mockTestParameters } | Should-Throw
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 0
        }

        It 'Should throw the correct error when Alter() method was called with invalid operation' {
            $mockInvalidOperationForAlterMethod = $true

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name   = 'NewFailsafe'
                    Ensure = 'Present'
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.UpdateFailsafeOperatorError -f $mockTestParameters.Name, $mockTestParameters.ServerName, $mockTestParameters.InstanceName
                )

                $null = { Set-TargetResource @mockTestParameters } |
                    Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is not in the desired state and Ensure is set to Absent' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
        }

        BeforeEach {
            $mockInvalidOperationForAlterMethod = $false
        }

        It 'Should not throw when removing the sql agent failsafe operator' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name   = 'FailsafeOp'
                    Ensure = 'Absent'
                }

                $null = Set-TargetResource @mockTestParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should throw the correct error when Alter() method was called with invalid operation' {
            $mockInvalidOperationForAlterMethod = $true

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockTestParameters = $mockDefaultParameters.Clone()

                $mockTestParameters += @{
                    Name   = 'FailsafeOp'
                    Ensure = 'Absent'
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.UpdateFailsafeOperatorError -f $mockTestParameters.Name, $mockTestParameters.ServerName, $mockTestParameters.InstanceName
                )

                $null = { Set-TargetResource @mockTestParameters } |
                    Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }
}
