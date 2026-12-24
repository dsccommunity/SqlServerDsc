<#
    .SYNOPSIS
        Unit test for DSC_SqlMemory DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlMemory'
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

Describe 'DSC_SqlMemory command metadata' {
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
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Test-TargetResource'
                MockParameterName = 'MinMemoryPercent'
                MockMinimum       = 1
                MockMaximum       = 100
            }
            @{
                MockCommandName   = 'Test-TargetResource'
                MockParameterName = 'MaxMemoryPercent'
                MockMinimum       = 1
                MockMaximum       = 100
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

                $mockValidateRange.MinRange | Should-Be $MockMinimum
                $mockValidateRange.MaxRange | Should-Be $MockMaximum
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
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Set-TargetResource'
                MockParameterName = 'MinMemoryPercent'
                MockMinimum       = 1
                MockMaximum       = 100
            }
            @{
                MockCommandName   = 'Set-TargetResource'
                MockParameterName = 'MaxMemoryPercent'
                MockMinimum       = 1
                MockMaximum       = 100
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

                $mockValidateRange.MinRange | Should-Be $MockMinimum
                $mockValidateRange.MaxRange | Should-Be $MockMaximum
            }
        }
    }

    Context 'When checking Get-SqlDscDynamicMaxMemory metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SqlDscDynamicMaxMemory').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking Get-SqlDscPercentMemory metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SqlDscPercentMemory').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Get-SqlDscPercentMemory'
                MockParameterName = 'PercentMemory'
                MockMinimum       = 1
                MockMaximum       = 100
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

                $mockValidateRange.MinRange | Should-Be $MockMinimum
                $mockValidateRange.MaxRange | Should-Be $MockMaximum
            }
        }
    }
}

Describe 'SqlMaxDop\Get-TargetResource' -Tag 'Get' {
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
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            $mockConnectSQL = {
                $mockMinServerMemoryObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name DisplayName -Value 'min server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name Description -Value 'Minimum size of server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name RunValue -Value 2048 -PassThru |
                    Add-Member -MemberType NoteProperty -Name ConfigValue -Value 2048 -PassThru -Force

                $mockMaxServerMemoryObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name DisplayName -Value 'max server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name Description -Value 'Maximum size of server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name RunValue -Value 10300 -PassThru |
                    Add-Member -MemberType NoteProperty -Name ConfigValue -Value 10300 -PassThru -Force

                $mockServerConfigurationObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'MinServerMemory' -Value $mockMinServerMemoryObject -PassThru |
                    Add-Member -MemberType NoteProperty -Name 'MaxServerMemory' -Value $mockMaxServerMemoryObject -PassThru -Force

                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType NoteProperty -Name 'Configuration' -Value $mockServerConfigurationObject -PassThru -Force
            }


            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
            Mock -CommandName Test-ActiveNode -MockWith {
                return $false
            }
        }

        It 'Should return the correct value for each property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.MinMemory | Should-Be 2048
                $result.MaxMemory | Should-Be 10300
                $result.IsActiveNode | Should-BeFalse
            }
        }
    }
}

Describe 'SqlMaxDop\Test-TargetResource' -Tag 'Test' {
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

    Context 'When specifying the wrong combination of parameters' {
        Context 'When specifying dynamic value together with a specific value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DynamicAlloc = $true
                    $mockTestTargetResourceParameters.MaxMemory = $true

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustBeNull, 'MaxMemory').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying dynamic value together with a percentage value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DynamicAlloc = $true
                    $mockTestTargetResourceParameters.MaxMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryPercentParamMustBeNull, 'MaxMemoryPercent').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying specific value together with a percentage value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MaxMemory = 8192
                    $mockTestTargetResourceParameters.MaxMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryPercentParamMustBeNull, 'MaxMemoryPercent').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying specific value together with a percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MinMemory = 8192
                    $mockTestTargetResourceParameters.MinMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MinMemoryPercentParamMustBeNull, 'MinMemoryPercent').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying $null as the specific value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MaxMemory = $null

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustNotBeNull, 'MaxMemory').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying 0 (zero) as the specific value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MaxMemory = 0

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustNotBeNull, 'MaxMemory').Message

                     $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When no specific values for maximum and minimum memory should be set (use default values)' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 0
                        MaxMemory    = 2147483647
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When specifying a specific value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MaxMemory = 10300

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When specifying a specific value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MinMemory = 2048

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When specifying to percentage value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    #$mockTestTargetResourceParameters.DynamicAlloc = $true
                    $mockTestTargetResourceParameters.MaxMemoryPercent = 50

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When specifying to percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 8192
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MinMemoryPercent = 50

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When specifying to use a dynamic value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192 # MB
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DynamicAlloc = $true

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When no specific values for maximum and minimum memory should be set (use default values)' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 1036
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Ensure = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When specifying a specific value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MaxMemory = 15000

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When specifying a specific value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MinMemory = 4096

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When specifying to percentage value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 16384 # MB
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    #$mockTestTargetResourceParameters.DynamicAlloc = $true
                    $mockTestTargetResourceParameters.MaxMemoryPercent = 50

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When specifying to percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 8192
                        MaxMemory    = 10300
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 16385 # MB
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.MinMemoryPercent = 50

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When specifying to use a dynamic value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $true
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 16384 # MB
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DynamicAlloc = $true

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the node is not the active node and parameter ProcessOnlyOnActiveNode is set to True' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName = 'MSSQLSERVER'
                        ServerName   = 'localhost'
                        MinMemory    = 2048
                        MaxMemory    = 8192
                        IsActiveNode = $false
                    }
                }

                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 16384 # MB
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.ProcessOnlyOnActiveNode = $true
                    $mockTestTargetResourceParameters.DynamicAlloc = $true

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }
    }
}

Describe 'SqlMaxDop\Set-TargetResource' -Tag 'Set' {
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
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When specifying the wrong combination of parameters' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                # Can return any value since the content is never used.
                return 'Anything'
            }
        }

        Context 'When specifying dynamic value together with a specific value for maximum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DynamicAlloc = $true
                    $mockSetTargetResourceParameters.MaxMemory = $true

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustBeNull, 'MaxMemory').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying dynamic value together with a percentage value for maximum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DynamicAlloc = $true
                    $mockSetTargetResourceParameters.MaxMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryPercentParamMustBeNull, 'MaxMemoryPercent').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying specific value together with a percentage value for maximum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 8192
                    $mockSetTargetResourceParameters.MaxMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryPercentParamMustBeNull, 'MaxMemoryPercent').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying specific value together with a percentage value for minimum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MinMemory = 8192
                    $mockSetTargetResourceParameters.MinMemoryPercent = 50

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MinMemoryPercentParamMustBeNull, 'MinMemoryPercent').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying $null as the specific value for maximum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = $null

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustNotBeNull, 'MaxMemory').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }

        Context 'When specifying 0 (zero) as the specific value for maximum memory' {
            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 0

                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.MaxMemoryParamMustNotBeNull, 'MaxMemory').Message

                     $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            $mockConnectSQL = {
                $mockMinServerMemoryObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name DisplayName -Value 'min server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name Description -Value 'Minimum size of server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name RunValue -Value 2048 -PassThru |
                    Add-Member -MemberType NoteProperty -Name ConfigValue -Value 2048 -PassThru -Force

                $mockMaxServerMemoryObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name DisplayName -Value 'max server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name Description -Value 'Maximum size of server memory (MB)' -PassThru |
                    Add-Member -MemberType NoteProperty -Name RunValue -Value 10300 -PassThru |
                    Add-Member -MemberType NoteProperty -Name ConfigValue -Value 10300 -PassThru -Force

                $mockServerConfigurationObject = New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'MinServerMemory' -Value $mockMinServerMemoryObject -PassThru |
                    Add-Member -MemberType NoteProperty -Name 'MaxServerMemory' -Value $mockMaxServerMemoryObject -PassThru -Force

                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                    Add-Member -MemberType NoteProperty -Name 'Configuration' -Value $mockServerConfigurationObject -PassThru -Force |
                    Add-Member -MemberType ScriptMethod -Name Alter -Value {
                        InModuleScope -ScriptBlock {
                            $script:mockMethodAlterWasRun += 1
                        }

                        if ($script:mockInvalidOperationAlterMethod)
                        {
                            throw 'Mock InvalidOperationException'
                        }

                        if ( $this.Configuration.MinServerMemory.ConfigValue -ne $mockExpectedMinMemoryForAlterMethod )
                        {
                            throw "Called mocked Alter() method without setting the right minimum server memory. Expected '{0}'. But was '{1}'." -f $mockExpectedMinMemoryForAlterMethod, $this.Configuration.MinServerMemory.ConfigValue
                        }

                        if ( $this.Configuration.MaxServerMemory.ConfigValue -ne $mockExpectedMaxMemoryForAlterMethod )
                        {
                            throw "Called mocked Alter() method without setting the right maximum server memory. Expected '{0}'. But was '{1}'." -f $mockExpectedMaxMemoryForAlterMethod, $this.Configuration.MaxServerMemory.ConfigValue
                        }
                    } -PassThru -Force
            }


            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
            Mock -CommandName Test-ActiveNode -MockWith {
                return $false
            }

        }

        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodAlterWasRun = 0
            }
        }

        Context 'When no specific values for maximum and minimum memory should be set (use default values)' {
            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 2147483647
                $mockExpectedMinMemoryForAlterMethod = 0

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Ensure = 'Absent'

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a specific value for maximum memory' {
            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 15000
                $mockExpectedMinMemoryForAlterMethod = 2048

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 15000

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a specific value for minimum memory' {
            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 10300
                $mockExpectedMinMemoryForAlterMethod = 4096

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MinMemory = 4096

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a percentage value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 8192
                $mockExpectedMinMemoryForAlterMethod = 2048

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemoryPercent = 50

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 10300
                $mockExpectedMinMemoryForAlterMethod = 8192

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MinMemoryPercent = 50

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a dynamic value for maximum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 8192
                $mockExpectedMinMemoryForAlterMethod = 2048

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DynamicAlloc = $true

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a dynamic value for maximum memory and specific value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 8192
                $mockExpectedMinMemoryForAlterMethod = 4096

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DynamicAlloc = $true
                    $mockSetTargetResourceParameters.MinMemory = 4096

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a dynamic value for maximum memory and percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscDynamicMaxMemory -MockWith {
                    return 16384
                }

                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 16384
                $mockExpectedMinMemoryForAlterMethod = 8192

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DynamicAlloc = $true
                    $mockSetTargetResourceParameters.MinMemoryPercent = 50

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a percentage value for maximum memory and specific value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 8192
                $mockExpectedMinMemoryForAlterMethod = 4096

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemoryPercent = 50
                    $mockSetTargetResourceParameters.MinMemory = 4096

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a specific value for maximum memory and specific value for minimum memory' {
            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 8192
                $mockExpectedMinMemoryForAlterMethod = 4096

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 8192
                    $mockSetTargetResourceParameters.MinMemory = 4096

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a specific value for maximum memory and percentage value for minimum memory' {
            BeforeAll {
                Mock -CommandName Get-SqlDscPercentMemory -MockWith {
                    return 8192
                }
            }

            It 'Should not throw and call the correct mocked method' {
                $mockExpectedMaxMemoryForAlterMethod = 16384
                $mockExpectedMinMemoryForAlterMethod = 8192

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 16384
                    $mockSetTargetResourceParameters.MinMemoryPercent = 50

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodAlterWasRun | Should-Be 1
                }
            }
        }

        Context 'When setting a value and method Alter() fails' {
            It 'Should not throw and call the correct mocked method' {
                $script:mockInvalidOperationAlterMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.MaxMemory = 15000

                    $mockErrorMessage = '*{0}*Mock InvalidOperationException*' -f ($script:localizedData.AlterServerMemoryFailed -f 'localhost', 'MSSQLSERVER')

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage

                    $mockMethodAlterWasRun | Should-Be 1
                }

                $script:mockInvalidOperationAlterMethod = $false
            }
        }
    }
}

Describe 'SqlMemory\Get-SqlDscDynamicMaxMemory' -Tag 'Helper' {
    Context 'When the physical memory should be calculated' {
        Context 'When number of cores is 2' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    return  [PSCustomObject]@{
                        NumberOfCores = 2
                    }
                } -ParameterFilter {
                    $ClassName -eq 'Win32_Processor'
                }
            }

            Context 'When OS Architecture is <MockOSArchitecture>' -ForEach @(
                @{
                    MockOSArchitecture = '64-bit'
                }
                @{
                    MockOSArchitecture = '32-bit'
                }
                @{
                    MockOSArchitecture = 'IA64-bit'
                }

            ) {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = $MockOSArchitecture
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is less than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 20426260480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-SqlDscDynamicMaxMemory

                            $result | Should-Be 14560
                        }
                    }
                }

                Context 'When physical memory is equal to 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 21474836480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-SqlDscDynamicMaxMemory

                            $result | Should-Be 16896
                        }
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-SqlDscDynamicMaxMemory

                            $result | Should-Be 25646
                        }
                    }
                }
            }
        }

        Context 'When number of cores is 4' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    return  [PSCustomObject]@{
                        NumberOfCores = 4
                    }
                } -ParameterFilter {
                    $ClassName -eq 'Win32_Processor'
                }
            }

            Context 'When OS Architecture is 64-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = '64-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 25134
                    }
                }
            }

            Context 'When OS Architecture is 32-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = '32-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 25390
                    }
                }
            }

            Context 'When OS Architecture is IA64-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = 'IA64-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 24622
                    }
                }
            }
        }

        Context 'When number of cores is 6' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    return  [PSCustomObject]@{
                        NumberOfCores = 6
                    }
                } -ParameterFilter {
                    $ClassName -eq 'Win32_Processor'
                }
            }

            Context 'When OS Architecture is 64-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = '64-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 24078
                    }
                }
            }

            Context 'When OS Architecture is 32-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = '32-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 24350
                    }
                }
            }

            Context 'When OS Architecture is IA64-bit' {
                BeforeAll {
                    Mock -CommandName Get-CimInstance -MockWith {
                        return [PSCustomObject]@{
                            OSArchitecture = 'IA64-bit'
                        }
                    } -ParameterFilter {
                        $ClassName -eq 'Win32_OperatingSystem'
                    }
                }

                Context 'When physical memory is more than 20480MB' {
                    BeforeAll {
                        Mock -CommandName Get-CimInstance -MockWith {
                            return New-Object -TypeName PSObject -Property @{
                                TotalPhysicalMemory = 31960596480
                            }
                        } -ParameterFilter {
                            $ClassName -eq 'Win32_ComputerSystem'
                        }
                    }

                    It 'Should return the correct max memory (in megabytes) value' {
                        $result = Get-SqlDscDynamicMaxMemory

                        $result | Should-Be 23534
                    }
                }
            }
        }
    }

    Context 'When the physical memory fails to be calculated' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                throw 'mocked unknown error'
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:localizedData.ErrorGetDynamicMaxMemory

                $null = { Get-SqlDscDynamicMaxMemory } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }
    }
}

Describe 'SqlMemory\Get-SqlDscPercentMemory' -Tag 'Helper' {
    Context 'When the physical memory should be calculated' {
        Context 'When physical memory is equal to 20480MB' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName PSObject -Property @{
                        TotalPhysicalMemory = 21474836480
                    }
                } -ParameterFilter {
                    $ClassName -eq 'Win32_ComputerSystem'
                }
            }

            It 'Should return the correct memory (in megabytes) value' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-SqlDscPercentMemory -PercentMemory 80

                    $result | Should-Be 16384
                }
            }
        }

        Context 'When physical memory is equal to 1218.4MB' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    return New-Object -TypeName PSObject -Property @{
                        TotalPhysicalMemory = 1596981248
                    }
                } -ParameterFilter {
                    $ClassName -eq 'Win32_ComputerSystem'
                }
            }

            It 'Should return the correct rounded memory (in megabytes) value' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Get-SqlDscPercentMemory -PercentMemory 50

                    $result | Should-Be 762
                }
            }
        }
    }

    Context 'When percentage of physical memory fails to be calculated' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                throw 'mocked unknown error'
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:localizedData.ErrorGetPercentMemory

                $null = { Get-SqlDscPercentMemory -PercentMemory 80 } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }
    }
}
