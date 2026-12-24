<#
    .SYNOPSIS
        Unit test for DSC_SqlAgentOperator DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAgentOperator'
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

Describe 'DSC_SqlAgentOperator command metadata' {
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
}

Describe 'DSC_SqlAgentOperator\Get-TargetResource' -Tag 'Get' {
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
                        Add-Member -MemberType 'ScriptProperty' -Name 'JobServer' -Value {
                            return (
                                New-Object -TypeName 'Object' |
                                    Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $mockServerName -PassThru |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Operators' -Value {
                                        return (
                                            New-Object -TypeName 'Object' |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Nancy' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'EmailAddress' -Value 'nancy@contoso.com' -PassThru -Force
                                        )
                                    } -PassThru
                            )
                        } -PassThru -Force
                )
            )
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
    }

    Context 'When the system is not in the desired state' {
        It 'Should return the state as absent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testParameters = $mockDefaultParameters
                $testParameters += @{
                    Name = 'MissingOperator'
                }

                $result = Get-TargetResource @testParameters

                $result.Ensure | Should-Be 'Absent'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testParameters = $mockDefaultParameters
                $testParameters += @{
                    Name = 'MissingOperator'
                }

                $result = Get-TargetResource @testParameters

                $result.ServerName | Should-Be $testParameters.ServerName
                $result.InstanceName | Should-Be $testParameters.InstanceName
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the system is in the desired state for a sql agent operator' {
        It 'Should return the state as present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testParameters = $mockDefaultParameters
                $testParameters += @{
                    Name = 'Nancy'
                }

                $result = Get-TargetResource @testParameters

                $result.Ensure | Should-Be 'Present'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testParameters = $mockDefaultParameters
                $testParameters += @{
                    Name = 'Nancy'
                }

                $result = Get-TargetResource @testParameters

                $result.ServerName | Should-Be $testParameters.ServerName
                $result.InstanceName | Should-Be $testParameters.InstanceName
                $result.Name | Should-Be $testParameters.Name
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the SQL Server instance is not found' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                return $null
            } -Verifiable
        }

        It 'Should return the same values as passed as parameters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $testParameters = $mockDefaultParameters
                $testParameters += @{
                    Name = 'Nancy'
                }

                $errorMessage = $script:localizedData.ConnectServerFailed -f $mockServerName, $mockInstanceName

                $null = { Get-TargetResource @testParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
            }
        }
    }
}

Describe 'DSC_SqlAgentOperator\Test-TargetResource' -Tag 'Test' {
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
        Context 'When desired sql agent operator does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'MissingOperator'
                        Ensure       = 'Absent'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = $null
                    }
                }
            }

            It 'Should return the state as false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name         = 'MissingOperator'
                        EmailAddress = 'missing@operator.com'
                        Ensure       = 'Present'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent operator exists but has the incorrect email' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = 'wrongEmail@contoso.com'
                    }
                }
            }

            It 'Should return the state as false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        EmailAddress = 'desiredEmail@contoso.com'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the operator should not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = 'wrongEmail@contoso.com'
                    }
                }
            }

            It 'Should return the state as false when non-desired sql agent operator exist' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name   = 'Nancy'
                        Ensure = 'Absent'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When desired sql agent operator exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = 'desiredEmail@contoso.com'
                    }
                }
            }

            It 'Should return the state as true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name   = 'Nancy'
                        Ensure = 'Present'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent operator exists and has the correct email' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = 'nancy@contoso.com'
                    }
                }
            }

            It 'Should return the state as true ' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        EmailAddress = 'nancy@contoso.com'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When desired sql agent operator does not exist' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'UnknownOperator'
                        Ensure       = 'Absent'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = $null
                    }
                }
            }

            It 'Should return the state as true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $testParameters = $mockDefaultParameters
                    $testParameters += @{
                        Name   = 'UnknownOperator'
                        Ensure = 'Absent'
                    }

                    $result = Test-TargetResource @testParameters
                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'DSC_SqlAgentOperator\Set-TargetResource' -Tag 'Set' {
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

        $mockInvalidOperationForCreateMethod = $false
        $mockInvalidOperationForDropMethod = $false
        $mockInvalidOperationForAlterMethod = $false
        $mockExpectedSqlAgentOperatorToCreate = 'Bob'
        $mockExpectedSqlAgentOperatorToDrop = 'Bill'

        $mockConnectSQL = {
            return @(
                (
                    New-Object -TypeName 'Object' |
                        Add-Member -MemberType 'ScriptProperty' -Name 'JobServer' -Value {
                            return (
                                New-Object -TypeName 'Object' |
                                    Add-Member -MemberType 'ScriptProperty' -Name 'Operators' -Value {
                                        return (
                                            New-Object -TypeName 'Object' |
                                                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'Nancy' -PassThru |
                                                Add-Member -MemberType 'NoteProperty' -Name 'EmailAddress' -Value 'nancy@contoso.com' -PassThru |
                                                Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                                                    if ($mockInvalidOperationForDropMethod)
                                                    {
                                                        throw 'Mock Drop Method was called with invalid operation.'
                                                    }

                                                    if ($this.Name -eq $mockExpectedSqlAgentOperatorToDrop)
                                                    {
                                                        throw "Called mocked Drop() method without dropping the right sql agent operator. Expected '{0}'. But was '{1}'." `
                                                            -f $mockExpectedSqlAgentOperatorToDrop, $this.Name
                                                    }
                                                } -PassThru |
                                                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                                                    if ($mockInvalidOperationForAlterMethod)
                                                    {
                                                        throw 'Mock Alter Method was called with invalid operation.'
                                                    }
                                                } -PassThru -Force
                                        )
                                    } -PassThru -Force
                            )
                        } -PassThru -Force
                )
            )
        }

        $mockNewSqlAgentOperator = {
            return @(
                (
                    New-Object -TypeName 'Object' |
                        # Using the value from the second property passed in the parameter ArgumentList of the cmdlet New-Object.
                        Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $ArgumentList[1] -PassThru |
                        Add-Member -MemberType 'NoteProperty' -Name 'EmailAddress' -Value $null -PassThru |
                        Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                            if ($mockInvalidOperationForCreateMethod)
                            {
                                throw 'Mock Create Method was called with invalid operation.'
                            }

                            if ($this.Name -ne $mockExpectedSqlAgentOperatorToCreate)
                            {
                                throw "Called mocked Create() method without adding the right sql agent operator. Expected '{0}'. But was '{1}'." `
                                    -f $mockExpectedSqlAgentOperatorToCreate, $this.Name
                            }
                        } -PassThru -Force
                )
            )
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            Mock -CommandName New-Object -MockWith $mockNewSqlAgentOperator -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
            } -Verifiable
        }

        Context 'When creating the sql agent operator' {
            It 'Should create the sql agent operator' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name   = 'Bob'
                        Ensure = 'Present'
                    }

                    $null = Set-TargetResource @setParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter {
                    $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Agent.Operator'
                } -Scope It -Times 1
            }
        }

        Context 'When creating a sql agent operator with email address' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Name         = 'Operator'
                        Ensure       = 'Absent'
                        ServerName   = $ServerName
                        InstanceName = $mockInstanceName
                        EmailAddress = ''
                    }
                }
            }

            It 'Should create the sql agent operator with email address' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name   = 'Bob'
                        EmailAddress = 'my@email'
                        Ensure = 'Present'
                    }

                    $null = Set-TargetResource @setParameters -ErrorAction 'Stop'
                }
            }
        }

        Context 'When changing the email address' {
            It 'Should update the email address' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        EmailAddress = 'newemail@contoso.com'
                    }

                    $null = Set-TargetResource @setParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When dropping the sql agent operator' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            }

            It 'Should drop the sql agent operator' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name   = 'Bill'
                        Ensure = 'Absent'
                    }

                    $null = Set-TargetResource @setParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When Create() method was called with invalid operation' {
            It 'Should throw the correct error' {
                $mockInvalidOperationForCreateMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name   = 'NewOperator'
                        Ensure = 'Present'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $script:localizedData.CreateOperatorSetError -f $setParameters.Name, $setParameters.ServerName, $setParameters.InstanceName
                    )

                    <#
                        Using wildcard for comparison due to that the mock throws and adds
                        the mocked exception message on top of the original message.
                    #>
                    $null = { Set-TargetResource @setParameters } |
                        Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }

                $mockInvalidOperationForCreateMethod = $false
            }
        }

        Context 'When Alter() method was called with invalid operation' {
            It 'Should not throw' {
                $mockInvalidOperationForAlterMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name         = 'Nancy'
                        Ensure       = 'Present'
                        EmailAddress = 'newemail@contoso.com'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $script:localizedData.UpdateOperatorSetError -f $setParameters.ServerName, $setParameters.InstanceName, $setParameters.Name, $setParameters.EmailAddress
                    )

                    <#
                        Using wildcard for comparison due to that the mock throws and adds
                        the mocked exception message on top of the original message.
                    #>
                    $null = { Set-TargetResource @setParameters } |
                        Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }

                $mockInvalidOperationForAlterMethod = $false
            }
        }

        Context 'When Drop() method was called with invalid operation' {
            It 'Should throw the correct error' {
                $mockInvalidOperationForDropMethod = $true

                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name   = 'Nancy'
                        Ensure = 'Absent'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $script:localizedData.DropOperatorSetError -f $setParameters.Name, $setParameters.ServerName, $setParameters.InstanceName
                    )

                    <#
                        Using wildcard for comparison due to that the mock throws and adds
                        the mocked exception message on top of the original message.
                    #>
                    $null = { Set-TargetResource @setParameters } |
                        Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }

                $mockInvalidOperationForDropMethod = $false
            }
        }

        Context 'When the SQL Server instance is not found' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith {
                    return $null
                } -Verifiable
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $setParameters = $mockDefaultParameters
                    $setParameters += @{
                        Name = 'Nancy'
                    }

                    $errorMessage = $script:localizedData.ConnectServerFailed -f $mockServerName, $mockInstanceName

                    $null = { Set-TargetResource @setParameters } | Should-Throw -ExceptionMessage ('*' + $errorMessage)
                }
            }
        }
    }
}
