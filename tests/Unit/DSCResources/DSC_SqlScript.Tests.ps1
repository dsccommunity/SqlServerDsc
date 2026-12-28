<#
    .SYNOPSIS
        Unit test for DSC_SqlScript DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    Add-Type -Path "$PSScriptRoot/../Stubs/SqlPowerShellSqlExecutionException.cs"
}

BeforeAll {
    $dscResourceName = 'DSC_SqlScript'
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

Describe 'DSC_SqlScript command metadata' {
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
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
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
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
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
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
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
}

Describe 'SqlScript\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Id           = 'Unit_Test'
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                SetFilePath  = 'set.sql'
                GetFilePath  = 'get.sql'
                TestFilePath = 'test.sql'
                Encrypt      = 'Optional'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When Get-TargetResource returns script results successfully' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                return ''
            }
        }

        It 'Should return the expected results' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.Id | Should-Be $mockGetTargetResourceParameters.Id
                $result.ServerInstance | Should-Be $mockGetTargetResourceParameters.ServerInstance
                $result.SetFilePath | Should-Be $mockGetTargetResourceParameters.SetFilePath
                $result.GetFilePath | Should-Be $mockGetTargetResourceParameters.GetFilePath
                $result.TestFilePath | Should-Be $mockGetTargetResourceParameters.TestFilePath
            }
        }
    }

    Context 'When Get-TargetResource returns script results successfully with query timeout' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                return ''
            }
        }

        It 'Should return the expected results' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockGetTargetResourceParameters.QueryTimeout = 30

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result | Should-HaveType ([System.Collections.Hashtable])
                $result.Id | Should-Be $mockGetTargetResourceParameters.Id
                $result.ServerInstance | Should-Be $mockGetTargetResourceParameters.ServerInstance
                $result.SetFilePath | Should-Be $mockGetTargetResourceParameters.SetFilePath
                $result.GetFilePath | Should-Be $mockGetTargetResourceParameters.GetFilePath
                $result.TestFilePath | Should-Be $mockGetTargetResourceParameters.TestFilePath
            }
        }
    }

    Context 'When Get-TargetResource throws an error when running the script in the GetFilePath parameter' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                throw 'Failed to run SQL Script'
            }
        }

        It 'Should throw the correct error from Invoke-Sqlcmd' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = 'Failed to run SQL Script'

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When the GetFilePath file is missing' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $false }
        }

        It 'Should throw the localized file not found exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $expectedError = $script:localizedData.GetScript_FileNotFound -f $script:mockGetTargetResourceParameters.GetFilePath

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage $expectedError
            }
        }
    }
}

Describe 'SqlScript\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Id           = 'Unit_Test'
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                SetFilePath  = 'set.sql'
                GetFilePath  = 'get.sql'
                TestFilePath = 'test.sql'
                Encrypt      = 'Optional'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When Set-TargetResource runs script without issue' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                return ''
            }
        }

        It 'Should complete without error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Set-TargetResource @mockSetTargetResourceParameters
            }
        }
    }

    Context 'When Set-TargetResource runs script without issue using timeout' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                return ''
            }
        }

        It 'Should complete without error with query timeout' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockSetTargetResourceParameters.QueryTimeout = 30

                $null = Set-TargetResource @mockSetTargetResourceParameters
            }
        }
    }

    Context 'When Set-TargetResource throws an error when running the script in the SetFilePath parameter' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $true }
            Mock -CommandName Invoke-SqlScript -MockWith {
                throw 'Failed to run SQL Script'
            }
        }


        It 'Should throw the correct error from Invoke-Sqlcmd' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = 'Failed to run SQL Script'

                $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When the SetFilePath file is missing' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $false }
        }

        It 'Should throw the localized file not found exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $expectedError = $script:localizedData.SetScript_FileNotFound -f $script:mockSetTargetResourceParameters.SetFilePath

                $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage $expectedError
            }
        }
    }
}

Describe 'SqlScript\Test-TargetResource' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                Id           = 'Unit_Test'
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                SetFilePath  = 'set.sql'
                GetFilePath  = 'get.sql'
                TestFilePath = 'test.sql'
                Encrypt      = 'Optional'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When Test-TargetResource runs script without issue' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith { return $true }
                Mock -CommandName Invoke-SqlScript
            }

            It 'Should return true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When Test-TargetResource runs script without issue with timeout' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith { return $true }
                Mock -CommandName Invoke-SqlScript
            }

            It 'Should return true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.QueryTimeout = 30

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When Invoke-SqlScript returns an SQL error code from the script that was ran' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith { return $true }
                Mock -CommandName Invoke-SqlScript -MockWith {
                    return 1
                }
            }

            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.QueryTimeout = 30

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When Test-TargetResource throws the exception SqlPowerShellSqlExecutionException when running the script in the TestFilePath parameter' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith { return $true }
                Mock -CommandName Invoke-SqlScript -MockWith {
                    throw New-Object -TypeName Microsoft.SqlServer.Management.PowerShell.SqlPowerShellSqlExecutionException
                }
            }

            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When Test-TargetResource throws an unexpected error when running the script in the TestFilePath parameter' {
            BeforeAll {
                Mock -CommandName Test-Path -MockWith { return $true }
                Mock -CommandName Invoke-SqlScript -MockWith {
                    throw 'Failed to run SQL Script'
                }
            }

            It 'Should throw the correct error from Invoke-Sqlcmd' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = 'Failed to run SQL Script'

                    $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }
    }

    Context 'When the TestFilePath file is missing' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { return $false }
        }

        It 'Should return false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-TargetResource @mockTestTargetResourceParameters

                $result | Should-BeFalse
            }
        }
    }
}
