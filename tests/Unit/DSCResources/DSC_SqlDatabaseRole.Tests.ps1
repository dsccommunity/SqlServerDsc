<#
    .SYNOPSIS
        Unit test for DSC_SqlDatabaseRole DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlDatabaseRole'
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

Describe 'DSC_SqlDatabaseRole command metadata' {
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
    }

    Context 'When checking Add-SqlDscDatabaseRoleMember metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Add-SqlDscDatabaseRoleMember').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking Remove-SqlDscDatabaseRoleMember metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Remove-SqlDscDatabaseRoleMember').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlDatabaseRole\Get-TargetResource' {
    BeforeAll {
        $mockConnectSQL = {
            return @(
                (
                    New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name InstanceName -Value 'MSSQLSERVER' -PassThru |
                    Add-Member -MemberType NoteProperty -Name ComputerNamePhysicalNetBIOS -Value 'localhost' -PassThru |
                    Add-Member -MemberType ScriptProperty -Name Databases -Value {
                        return @{
                            'AdventureWorks' = @((
                                    New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name Name -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsUpdateable' -Value $false -PassThru |
                                    Add-Member -MemberType ScriptProperty -Name Users -Value {
                                        return @{
                                            'John' = New-Object -TypeName Object
                                            'CONTOSO\KingJulian' = New-Object -TypeName Object
                                            'CONTOSO\SQLAdmin' = New-Object -TypeName Object
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType ScriptProperty -Name Roles -Value {
                                        return @{
                                            'MyRole' = @((
                                                    New-Object -TypeName Object |
                                                    Add-Member -MemberType NoteProperty -Name Name -Value 'MyRole' -PassThru |
                                                    Add-Member -MemberType ScriptMethod -Name EnumMembers -Value {
                                                        if ($mockInvalidOperationForEnumMethod)
                                                        {
                                                            throw 'Mock EnumMembers Method was called with invalid operation.'
                                                        }
                                                        else
                                                        {
                                                            return @('John', 'CONTOSO\KingJulian')
                                                        }
                                                    } -PassThru
                                                ))
                                            'MySecondRole' = @((
                                                    New-Object -TypeName Object |
                                                    Add-Member -MemberType NoteProperty -Name Name -Value 'MySecondRole' -PassThru -Force
                                                ))
                                        }
                                    } -PassThru -Force
                                ))
                        }
                    } -PassThru -Force
                )
            )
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

    Context 'When only key parameters have values and database name does not exist' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'unknownDatabaseName'
                $mockGetTargetResourceParameters.Name         = 'MyRole'
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $errorMessage = $script:localizedData.DatabaseNotFound -f $mockGetTargetResourceParameters.DatabaseName

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
            }
        }

        It 'Should call the mock function Connect-SQL' {
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope Context -Times 1
        }
    }

    Context 'When only key parameters have values and the role does not exist' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'UnknownRoleName'
            }
        }

        It 'Should return the state as Absent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Absent'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Members | Should-BeFalsy
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.DatabaseName | Should-Be $mockGetTargetResourceParameters.DatabaseName
                $result.Name | Should-Be $mockGetTargetResourceParameters.Name
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When only key parameters have values and the role exists' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'MyRole'
            }
        }

        It 'Should return the state as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should call the mock function Connect-SQL' {
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope Context -Times 1
        }
    }

    Context 'When role does not exist and the database is not updatable' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'UnknownRoleName'
            }
        }

        It 'Should return the state as Absent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.Ensure | Should-Be 'Absent'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.Members | Should-BeFalsy
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.DatabaseName | Should-Be $mockGetTargetResourceParameters.DatabaseName
                $result.Name | Should-Be $mockGetTargetResourceParameters.Name
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return $false for the property DatabaseIsUpdateable' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.DatabaseIsUpdateable | Should-BeFalse
            }
        }
    }

    Context 'When only key parameters have values and throwing with EnumMembers method' {
        BeforeEach {
            $mockInvalidOperationForEnumMethod = $true

            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'MyRole'
            }
        }

        AfterAll {
            $mockInvalidOperationForEnumMethod = $false
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $errorMessage = $script:localizedData.EnumDatabaseRoleMemberNamesError -f 'MyRole', 'AdventureWorks'

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage + '*')
            }
        }

        It 'Should call the mock function Connect-SQL' {
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope Context -Times 1
        }
    }

    Context 'When parameter Members is assigned a value, the role exists, and the role members are in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'MyRole'
                $mockGetTargetResourceParameters.Members      = @('John', 'CONTOSO\KingJulian')
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as True' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as not null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Members | Should-BeCollection $mockGetTargetResourceParameters.Members
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as string array' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                ($result.Members -is [System.String[]]) | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.DatabaseName | Should-Be $mockGetTargetResourceParameters.DatabaseName
                $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                $result.Members | Should-BeCollection $mockGetTargetResourceParameters.Members
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When parameter Members is assigned a value, the role exists, and the role members are not in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name         = 'MyRole'
                $mockGetTargetResourceParameters.Members      = @('John', 'CONTOSO\SQLAdmin')
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as string array' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                ($result.Members -is [System.String[]]) | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When both parameters MembersToInclude and Members are assigned a value' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.Members          = @('John', 'CONTOSO\KingJulian')
                $mockGetTargetResourceParameters.MembersToInclude = 'John'
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $errorMessage = $script:localizedData.MembersToIncludeAndExcludeParamMustBeNull

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
            }
        }

        It 'Should call the mock function Connect-SQL' {
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope Context -Times 1
        }
    }

    Context 'When parameter MembersToInclude is assigned a value, the role exists, and the role members are in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.MembersToInclude = 'John'
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as True' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as not null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Members | Should-BeTruthy
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as string array' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                ($result.Members -is [System.String[]]) | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.DatabaseName | Should-Be $mockGetTargetResourceParameters.DatabaseName
                $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                $result.MembersToInclude | Should-Be $mockGetTargetResourceParameters.MembersToInclude
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When parameter MembersToInclude is assigned a value, the role exists, and the role members are not in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.MembersToInclude = 'CONTOSO\SQLAdmin'
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as string array' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                ($result.Members -is [System.String[]]) | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When both parameters MembersToExclude and Members are assigned a value' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.Members          = @('John', 'CONTOSO\KingJulian')
                $mockGetTargetResourceParameters.MembersToExclude = 'John'

            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $errorMessage = $script:localizedData.MembersToIncludeAndExcludeParamMustBeNull

                $null = { Get-TargetResource @mockGetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
            }
        }

        It 'Should call the mock function Connect-SQL' {
            Should-Invoke -CommandName Connect-SQL -Exactly -Scope Context -Times 1
        }
    }

    Context 'When parameter MembersToExclude is assigned a value, the role exists, and the role members are in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.MembersToExclude = 'CONTOSO\SQLAdmin'
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as True' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                $result.DatabaseName | Should-Be $mockGetTargetResourceParameters.DatabaseName
                $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                $result.MembersToExclude | Should-Be $mockGetTargetResourceParameters.MembersToExclude
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When parameter MembersToExclude is assigned a value, the role exists, and the role members are not in the desired state' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $mockGetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                $mockGetTargetResourceParameters.Name             = 'MyRole'
                $mockGetTargetResourceParameters.MembersToExclude = 'CONTOSO\KingJulian'
            }
        }

        It 'Should return Ensure as Present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return MembersInDesiredState as False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                $result.MembersInDesiredState | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the members as string array' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters
                ($result.Members -is [System.String[]]) | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlDatabaseRole\Test-TargetResource' -Tag 'Test' {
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

    Context 'When the system is in the desired' {
        Context 'When the role should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        MembersInDesiredState = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Present'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the role should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                        MembersInDesiredState = $true
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired' {
        Context 'When the role should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        MembersInDesiredState = $false
                        DatabaseIsUpdateable = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the role should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                        MembersInDesiredState = $false
                        DatabaseIsUpdateable = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Present'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the role is present but the members are not in the desired state' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        MembersInDesiredState = $false
                        DatabaseIsUpdateable = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Present'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the role should not exist but the database is not updateable' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        MembersInDesiredState = $false
                        DatabaseIsUpdateable = $false
                    }
                }
            }

            It 'Should return $true even if the desired database role exists' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'MyRole'
                    $mockTestTargetResourceParameters.Ensure       = 'Absent'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue -Because 'the database is not updatable'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the role should exist but the database is not updateable' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        MembersInDesiredState = $false
                        DatabaseIsUpdateable = $false
                    }
                }
            }

            It 'Should return $true even if the desired database role does not exists' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockTestTargetResourceParameters.Name         = 'NewRole'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue -Because 'the database is not updatable'
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlDatabaseRole\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        $mockConnectSQL = {
            return @(
                (
                    New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name InstanceName -Value 'MSSQLSERVER' -PassThru |
                    Add-Member -MemberType NoteProperty -Name ComputerNamePhysicalNetBIOS -Value 'localhost' -PassThru |
                    Add-Member -MemberType ScriptProperty -Name 'Databases' -Value {
                        return @{
                            'AdventureWorks' = @((
                                    New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'AdventureWorks' -PassThru |
                                    Add-Member -MemberType ScriptProperty -Name 'Users' -Value {
                                        return @{
                                            'John' = New-Object -TypeName Object
                                            'CONTOSO\KingJulian' = New-Object -TypeName Object
                                            'CONTOSO\SQLAdmin' = New-Object -TypeName Object
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType ScriptProperty -Name 'Roles' -Value {
                                        return @{
                                            'MyRole' = @((
                                                    New-Object -TypeName Object |
                                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'MyRole' -PassThru |
                                                    Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                                                        if ($mockInvalidOperationForDropMethod)
                                                        {
                                                            throw 'Mock Drop method was called with invalid operation.'
                                                        }

                                                        InModuleScope -ScriptBlock {
                                                            $script:mockMethodDropWasCalled += 1
                                                        }
                                                    } -PassThru |
                                                    Add-Member -MemberType ScriptMethod -Name 'EnumMembers' -Value {
                                                        return @('John', 'CONTOSO\KingJulian')
                                                    } -PassThru
                                                ))
                                            'MySecondRole' = @((
                                                    New-Object -TypeName Object |
                                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'MySecondRole' -PassThru -Force
                                                ))
                                        }
                                    } -PassThru -Force
                                ))
                        }
                    } -PassThru -Force
                )
            )
        }

        $mockNewObjectDatabaseRole = {
            return @(
                New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'Name' -Value 'MyRole' -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'Create' -Value {
                    if ($mockInvalidOperationForCreateMethod)
                    {
                        throw 'Mock Create method was called with invalid operation.'
                    }

                    InModuleScope -ScriptBlock {
                        $script:mockMethodCreateWasCalled += 1
                    }
                } -PassThru -Force
            )
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
        Mock -CommandName New-Object -MockWith $mockNewObjectDatabaseRole -ParameterFilter {
            $TypeName -eq 'Microsoft.SqlServer.Management.Smo.DatabaseRole'
        }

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
            $script:mockMethodDropWasCalled = 0
            $script:mockMethodCreateWasCalled = 0

            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When database role should not exist' {
            It 'Should not throw when calling the Drop method' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name         = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure       = 'Absent'

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodDropWasCalled | Should-Be 1
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the Drop() method fails' {
            It 'Should throw the correct error' {
                $mockInvalidOperationForDropMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name         = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure       = 'Absent'

                    $errorMessage = $script:localizedData.DropDatabaseRoleError -f 'MyRole', 'AdventureWorks'

                    $null = {
                        Set-TargetResource @mockSetTargetResourceParameters
                    } | Should-Throw -ExceptionMessage ('*' + $errorMessage +'*Mock Drop method was called with invalid operation.*')
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                $mockInvalidOperationForDropMethod = $false
            }
        }

        Context 'When the role should exist' {
            It 'Should not throw and call the correct mocked method' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name         = 'DatabaseRoleToAdd'
                    $mockSetTargetResourceParameters.Ensure       = 'Present'

                    $null = Set-TargetResource @mockSetTargetResourceParameters

                    $mockMethodCreateWasCalled | Should-Be 1
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter {
                    $TypeName -eq 'Microsoft.SqlServer.Management.Smo.DatabaseRole'
                } -Scope Context -Times 1
            }
        }

        Context 'When the Create() method fails' {
            It 'Should throw the correct error' {
                $mockInvalidOperationForCreateMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name         = 'DatabaseRoleToAdd'
                    $mockSetTargetResourceParameters.Ensure       = 'Present'

                    $errorMessage = $script:localizedData.CreateDatabaseRoleError -f 'DatabaseRoleToAdd', 'AdventureWorks'

                    $null = {
                        Set-TargetResource @mockSetTargetResourceParameters
                    } | Should-Throw -ExceptionMessage ('*' + $errorMessage +'*Mock Create method was called with invalid operation.*')
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                $mockInvalidOperationForCreateMethod = $false
            }
        }

        Context 'When both parameters Members and MembersToExclude are assigned a value' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name             = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure           = 'Present'
                    $mockSetTargetResourceParameters.Members          = @('John', 'CONTOSO\KingJulian')
                    $mockSetTargetResourceParameters.MembersToExclude = 'CONTOSO\KingJulian'

                    $errorMessage = $script:localizedData.MembersToIncludeAndExcludeParamMustBeNull

                    $null = {
                        Set-TargetResource @mockSetTargetResourceParameters
                    } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When both parameters Members and MembersToInclude are assigned a value' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name             = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure           = 'Present'
                    $mockSetTargetResourceParameters.Members          = @('John', 'CONTOSO\KingJulian')
                    $mockSetTargetResourceParameters.MembersToInclude = 'CONTOSO\SQLAdmin'

                    $errorMessage = $script:localizedData.MembersToIncludeAndExcludeParamMustBeNull

                    $null = {
                        Set-TargetResource @mockSetTargetResourceParameters
                    } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When specifying parameter Members to both add and remove members' {
            BeforeAll {
                Mock -CommandName Add-SqlDscDatabaseRoleMember
                Mock -CommandName Remove-SqlDscDatabaseRoleMember
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name         = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure       = 'Present'
                    <#
                        This should remove the mocked member 'CONTOSO\KingJulian' which
                        is mocked in the EnumMembers() method.
                    #>
                    $mockSetTargetResourceParameters.Members      = @('John', 'CONTOSO\SQLAdmin')

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscDatabaseRoleMember -Exactly -ParameterFilter {
                    $MemberName -eq 'CONTOSO\SQLAdmin'
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscDatabaseRoleMember -Exactly -ParameterFilter {
                    $MemberName -eq 'CONTOSO\KingJulian'
                } -Scope It -Times 1
            }
        }

        Context 'When specifying parameter MembersToInclude' {
            BeforeAll {
                Mock -CommandName Add-SqlDscDatabaseRoleMember
                Mock -CommandName Remove-SqlDscDatabaseRoleMember
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name             = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure           = 'Present'
                    <#
                        This should add the member since it is not returned by the
                        EnumMembers() mocked method.
                    #>
                    $mockSetTargetResourceParameters.MembersToInclude = @('CONTOSO\SQLAdmin')

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Add-SqlDscDatabaseRoleMember -Exactly -ParameterFilter {
                    $MemberName -eq 'CONTOSO\SQLAdmin'
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlDscDatabaseRoleMember -Exactly -Scope It -Times 0
            }
        }

        Context 'When specifying parameter MembersToExclude' {
            BeforeAll {
                Mock -CommandName Add-SqlDscDatabaseRoleMember
                Mock -CommandName Remove-SqlDscDatabaseRoleMember
            }

            It 'Should not throw and call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.DatabaseName     = 'AdventureWorks'
                    $mockSetTargetResourceParameters.Name             = 'MyRole'
                    $mockSetTargetResourceParameters.Ensure           = 'Present'
                    <#
                        This should add the member since it is not returned by the
                        EnumMembers() mocked method.
                    #>
                    $mockSetTargetResourceParameters.MembersToExclude = @('CONTOSO\KingJulian')

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Add-SqlDscDatabaseRoleMember -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlDscDatabaseRoleMember -Exactly -ParameterFilter {
                    $MemberName -eq 'CONTOSO\KingJulian'
                } -Scope It -Times 1
            }
        }
    }
}

Describe 'Add-SqlDscDatabaseRoleMember' -Tag 'Helper' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockInvalidOperationForAddMemberMethod = $false

            $script:mockSqlDatabaseObject = @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'AdventureWorks' -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'Users' -Value {
                                return @{
                                    'John' = New-Object -TypeName Object
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'Roles' -Value {
                                return @{
                                    'MyRole' = @(
                                        (
                                            New-Object -TypeName Object |
                                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'MyRole' -PassThru |
                                            Add-Member -MemberType ScriptMethod -Name 'AddMember' -Value {
                                                param
                                                (
                                                    [Parameter()]
                                                    [System.String]
                                                    $Name
                                                )

                                                if ($mockInvalidOperationForAddMemberMethod)
                                                {
                                                    throw 'Mock AddMember Method was called with invalid operation.'
                                                }

                                                $script:mockMethodAddMemberWasCalled += 1
                                            } -PassThru -Force
                                        )
                                    )
                                }
                            } -PassThru -Force
                    )
                )
        }
    }

    Context 'When calling with a role that does not exist' {
        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:localizedData.DatabaseRoleOrUserNotFound -f 'MissingRole', 'MissingUser', 'AdventureWorks'
                $null = {
                    Add-SqlDscDatabaseRoleMember -SqlDatabaseObject $mockSqlDatabaseObject -Name 'MissingRole' -MemberName 'MissingUser'
                } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
            }
        }
    }

    Context 'When add a member from a role' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodAddMemberWasCalled = 0
            }
        }

        It 'Should call the correct method' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Add-SqlDscDatabaseRoleMember -SqlDatabaseObject $mockSqlDatabaseObject -Name 'MyRole' -MemberName 'John'

                $mockMethodAddMemberWasCalled | Should-Be 1
            }
        }
    }

    Context 'When method AddMember() fails' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockInvalidOperationForAddMemberMethod = $true
            }
        }

        AfterAll {
            InModuleScope -ScriptBlock {
                $script:mockInvalidOperationForAddMemberMethod = $false
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:localizedData.AddDatabaseRoleMemberError -f 'John', 'MyRole', 'AdventureWorks'

                $null = {
                    Add-SqlDscDatabaseRoleMember -SqlDatabaseObject $mockSqlDatabaseObject -Name 'MyRole' -MemberName 'John'
                } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*Mock AddMember Method was called with invalid operation.*')
            }
        }
    }
}

Describe 'Remove-SqlDscDatabaseRoleMember' -Tag 'Helper' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockInvalidOperationForDropMemberMethod = $false

            $script:mockSqlDatabaseObject = @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'AdventureWorks' -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'Users' -Value {
                                return @{
                                    'John' = New-Object -TypeName Object
                                }
                            } -PassThru |
                            Add-Member -MemberType ScriptProperty -Name 'Roles' -Value {
                                return @{
                                    'MyRole' = @(
                                        (
                                            New-Object -TypeName Object |
                                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'MyRole' -PassThru |
                                            Add-Member -MemberType ScriptMethod -Name 'DropMember' -Value {
                                                param
                                                (
                                                    [Parameter()]
                                                    [System.String]
                                                    $Name
                                                )

                                                if ($mockInvalidOperationForDropMemberMethod)
                                                {
                                                    throw 'Mock DropMember Method was called with invalid operation.'
                                                }

                                                $script:mockMethodDropMemberWasCalled += 1
                                            } -PassThru -Force
                                        )
                                    )
                                }
                            } -PassThru -Force
                    )
                )
        }
    }

    Context 'When removing a member from a role' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodDropMemberWasCalled = 0
            }
        }

        It 'Should call the correct method' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Remove-SqlDscDatabaseRoleMember -SqlDatabaseObject $mockSqlDatabaseObject -Name 'MyRole' -MemberName 'MyRole'

                $mockMethodDropMemberWasCalled | Should-Be 1
            }
        }
    }

    Context 'When method DropMember() fails' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockInvalidOperationForDropMemberMethod = $true
            }
        }

        AfterAll {
            InModuleScope -ScriptBlock {
                $script:mockInvalidOperationForDropMemberMethod = $false
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:localizedData.DropDatabaseRoleMemberError -f 'MyRole', 'MyRole', 'AdventureWorks'

                $null = {
                    Remove-SqlDscDatabaseRoleMember -SqlDatabaseObject $mockSqlDatabaseObject -Name 'MyRole' -MemberName 'MyRole'
                } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*Mock DropMember Method was called with invalid operation.*')
            }
        }
    }
}
