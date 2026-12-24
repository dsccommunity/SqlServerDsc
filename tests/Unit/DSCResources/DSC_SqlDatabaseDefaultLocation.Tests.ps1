<#
    .SYNOPSIS
        Unit test for DSC_SqlDatabaseDefaultLocation DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlDatabaseDefaultLocation'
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

Describe 'DSC_SqlDatabaseDefaultLocation command metadata' {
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
                MockParameterName  = 'Type'
                MockExpectedValues = @('Data', 'Log', 'Backup')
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
                MockParameterName  = 'Type'
                MockExpectedValues = @('Data', 'Log', 'Backup')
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
                MockParameterName  = 'Type'
                MockExpectedValues = @('Data', 'Log', 'Backup')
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

Describe 'SqlDatabaseDefaultLocation\Get-TargetResource' {
    BeforeAll {
        $mockConnectSQL = {
            $mockSmoServer = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server

            $mockSmoServer.InstanceName = 'MSSQLSERVER'
            $mockSmoServer.ComputerNamePhysicalNetBIOS = 'localhost'
            $mockSmoServer.DefaultFile = 'C:\Program Files\Data\'
            $mockSmoServer.DefaultLog = 'C:\Program Files\Log\'
            <#
                Ending backslash is not set on the backup directory path here
                because of a regression test for issue #1307.
            #>
            $mockSmoServer.BackupDirectory = 'C:\Program Files\Backup'

            return $mockSmoServer
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Test-ActiveNode -MockWith {
                return $true
            }
        }

        Context 'When passing the parameter Type with the value ''<Type>''' -ForEach @(
            @{
                Type               = 'Data'
                Path               = 'C:\Program Files\Data\'
            },
            @{
                Type               = 'Log'
                Path               = 'C:\Program Files\Log\'
            },
            @{
                Type               = 'Backup'
                # Ending backslash is removed because of regression test for issue #1307.
                Path               = 'C:\Program Files\Backup'
            }
        ) {
            It 'Should return the correct values' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters -Type $Type -Path $Path

                    # Ending backslash is removed because of regression test for issue #1307.
                    $getTargetResourceResult.Path | Should-Be $Path
                    $getTargetResourceResult.Type | Should-Be $Type
                    $getTargetResourceResult.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $getTargetResourceResult.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    $getTargetResourceResult.IsActiveNode | Should-BeTrue
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlDatabaseDefaultLocation\Test-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When passing the parameter Type with the value ''<Type>''' -ForEach @(
            @{
                Type               = 'Data'
                Path               = 'C:\Program Files\Data\'
            },
            @{
                Type               = 'Log'
                Path               = 'C:\Program Files\Log\'
            },
            @{
                Type               = 'Backup'
                # Ending backslash is removed because of regression test for issue #1307.
                Path               = 'C:\Program Files\Backup'
            }
        ) {
            BeforeEach {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Type               = $Type
                        Path               = $Path
                        ServerName         = 'localhost'
                        InstanceName       = 'MSSQLSERVER'
                        IsActiveNode       = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testTargetResourceResult = Test-TargetResource @mockTestTargetResourceParameters -Type $Type -Path $Path

                    $testTargetResourceResult | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When Get-TargetResource returns the property IsActiveNode as <IsActiveNode>' -ForEach @(
            @{
                IsActiveNode = $false
            }
            @{
                IsActiveNode = $true
            }
        ) {
            BeforeEach {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Type               = 'Data'
                        Path               = 'C:\Program Files\Data\'
                        ServerName         = 'localhost'
                        InstanceName       = 'MSSQLSERVER'
                        IsActiveNode       = $IsActiveNode
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.ProcessOnlyOnActiveNode = $true
                    $mockTestTargetResourceParameters.Type = 'Data'
                    $mockTestTargetResourceParameters.Path = 'C:\Program Files\Data\'

                    $testTargetResourceResult = Test-TargetResource @mockTestTargetResourceParameters

                    $testTargetResourceResult | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When passing the parameter Type with the value ''<Type>''' -ForEach @(
            @{
                Type               = 'Data'
                Path               = 'C:\Program Files\Data\'
            },
            @{
                Type               = 'Log'
                Path               = 'C:\Program Files\Log\'
            },
            @{
                Type               = 'Backup'
                # Ending backslash is removed because of regression test for issue #1307.
                Path               = 'C:\Program Files\Backup'
            }
        ) {
            BeforeEach {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Type               = $Type
                        Path               = 'C:\OtherPath'
                        ServerName         = 'localhost'
                        InstanceName       = 'MSSQLSERVER'
                        IsActiveNode       = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testTargetResourceResult = Test-TargetResource @mockTestTargetResourceParameters -Type $Type -Path $Path

                    $testTargetResourceResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When Get-TargetResource returns the property IsActiveNode as <IsActiveNode>' -ForEach @(
            @{
                IsActiveNode = $false
                ExpectedReturnValue = $true
            }
            @{
                IsActiveNode = $true
                ExpectedReturnValue = $false
            }
        ) {
            BeforeEach {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Type               = 'Data'
                        Path               = 'C:\OtherPath'
                        ServerName         = 'localhost'
                        InstanceName       = 'MSSQLSERVER'
                        IsActiveNode       = $IsActiveNode
                    }
                }
            }

            It 'Should return <ExpectedReturnValue>' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.ProcessOnlyOnActiveNode = $true
                    $mockTestTargetResourceParameters.Type = 'Data'
                    $mockTestTargetResourceParameters.Path = 'C:\Program Files\Data\'

                    $testTargetResourceResult = Test-TargetResource @mockTestTargetResourceParameters

                    $testTargetResourceResult | Should-Be $ExpectedReturnValue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlDatabaseDefaultLocation\Set-TargetResource' {
    BeforeAll {
        $mockConnectSQL = {
            $mockSmoServer = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server |
            Add-Member -MemberType ScriptMethod -Name Alter -Value {
                if ($mockInvalidOperationForAlterMethod)
                {
                    throw 'Mock Alter Method was called with invalid operation.'
                }

                InModuleScope -ScriptBlock {
                    $script:methodAlterWasCalled += 1
                }
            } -PassThru -Force

            $mockSmoServer.InstanceName = 'MSSQLSERVER'
            $mockSmoServer.ComputerNamePhysicalNetBIOS = 'localhost'
            $mockSmoServer.DefaultFile = 'C:\Program Files\Data\'
            $mockSmoServer.DefaultLog = 'C:\Program Files\Log\'
            <#
                Ending backslash is not set on the backup directory path here
                because of a regression test for issue #1307.
            #>
            $mockSmoServer.BackupDirectory = 'C:\Program Files\Backup'

            return $mockSmoServer
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:methodAlterWasCalled = 0

            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }
        }

        Context 'When passing the parameter Type with the value ''<Type>''' -ForEach @(
            @{
                Type               = 'Data'
                Path               = 'C:\Program Files\NewData\'
            },
            @{
                Type               = 'Log'
                Path               = 'C:\Program Files\NewLog\'
            },
            @{
                Type               = 'Backup'
                # Ending backslash is present because of regression test for issue #1307.
                Path               = 'C:\Program Files\NewBackup\'
            }
        ) {
            It 'Should not throw and call the correct method and mock' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockGetTargetResourceParameters -Type $Type -Path $Path -ErrorAction 'Stop'

                    $script:methodAlterWasCalled | Should-Be 1
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the method Alter() fails' {
            It 'Should throw the correct error message' {
                $mockInvalidOperationForAlterMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.ChangingPathFailed

                    $null = { Set-TargetResource @mockGetTargetResourceParameters -Type 'Data' -Path 'C:\AnyPath' } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                    $script:methodAlterWasCalled | Should-Be 0
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                $mockInvalidOperationForAlterMethod = $false
            }
        }

        Context 'When passing the parameter RestartService with the value $true' {
            BeforeAll {
                Mock -CommandName Restart-SqlService
            }

            It 'Should not throw and call the correct method and mock' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockGetTargetResourceParameters.Type = 'Data'
                    $mockGetTargetResourceParameters.Path = 'C:\AnyPath'
                    $mockGetTargetResourceParameters.RestartService = $true

                    $null = Set-TargetResource @mockGetTargetResourceParameters -ErrorAction 'Stop'

                    $script:methodAlterWasCalled | Should-Be 1
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the path passed in the parameter Path does not exist' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith {
                    return $false
                }
            }

            It 'Should not throw and call the correct method and mock' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.InvalidPath -f 'C:\AnyPath'

                    $null = { Set-TargetResource @mockGetTargetResourceParameters -Type 'Data' -Path 'C:\AnyPath' } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                    $script:methodAlterWasCalled | Should-Be 0
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 0
            }
        }
    }
}
