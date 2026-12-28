<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Invoke-SqlScript' -Tag 'InvokeSqlScript' {
    BeforeAll {
        $invokeScriptFileParameters = @{
            ServerInstance = Get-ComputerName
            InputFile      = 'set.sql'
        }

        $invokeScriptQueryParameters = @{
            ServerInstance = Get-ComputerName
            Query          = 'Test Query'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Invoke-SqlScript').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
            @{
                MockCommandName        = 'Invoke-SqlScript'
                MockParameterSetName   = 'File'
                MockExpectedParameters = '-ServerInstance <string> -InputFile <string> [-Credential <pscredential>] [-QueryTimeout <uint>] [-Variable <string[]>] [-DisableVariables <bool>] [-Encrypt <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Invoke-SqlScript'
                MockParameterSetName   = 'Query'
                MockExpectedParameters = '-ServerInstance <string> -Query <string> [-Credential <pscredential>] [-QueryTimeout <uint>] [-Variable <string[]>] [-DisableVariables <bool>] [-Encrypt <string>] [<CommonParameters>]'
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
            @{
                MockCommandName        = 'Invoke-SqlScript'
                MockParameterSetName   = 'File'
                MockExpectedParameters = '-ServerInstance <string> -InputFile <string> [-Credential <pscredential>] [-QueryTimeout <uint32>] [-Variable <string[]>] [-DisableVariables <bool>] [-Encrypt <string>] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Invoke-SqlScript'
                MockParameterSetName   = 'Query'
                MockExpectedParameters = '-ServerInstance <string> -Query <string> [-Credential <pscredential>] [-QueryTimeout <uint32>] [-Variable <string[]>] [-DisableVariables <bool>] [-Encrypt <string>] [<CommonParameters>]'
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Invoke-SqlScript'
                MockParameterName  = 'Encrypt'
                MockExpectedValues = @('Mandatory', 'Optional', 'Strict')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }
    }

    Context 'Invoke-SqlScript fails to import SQLPS module' {
        BeforeAll {
            $throwMessage = 'Failed to import SQLPS module.'

            Mock -CommandName Import-SqlDscPreferredModule -MockWith {
                throw $throwMessage
            }
        }

        It 'Should throw the correct error from Import-Module' {
            $null = { Invoke-SqlScript @invokeScriptFileParameters } | Should-Throw -ExceptionMessage $throwMessage
        }
    }

    Context 'Invoke-SqlScript is called with credentials' {
        BeforeAll {
            # Import PowerShell module SqlServer stub cmdlets.
            Import-SQLModuleStub

            $mockPasswordPlain = 'password'
            $mockUsername = 'User'

            $password = ConvertTo-SecureString -String $mockPasswordPlain -AsPlainText -Force
            $credential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList $mockUsername, $password

            Mock -CommandName Import-SqlDscPreferredModule
            Mock -CommandName Invoke-SqlCmd -ParameterFilter {
                $Username -eq $mockUsername -and $Password -eq $mockPasswordPlain
            }
        }

        AfterAll {
            # Remove PowerShell module SqlServer stub cmdlets.
            Remove-SqlModuleStub
        }

        It 'Should call Invoke-SqlCmd with correct File ParameterSet parameters' {
            $invokeScriptFileParameters.Add('Credential', $credential)
            $null = Invoke-SqlScript @invokeScriptFileParameters

            Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                $Username -eq $mockUsername -and $Password -eq $mockPasswordPlain
            } -Scope It -Times 1
        }

        It 'Should call Invoke-SqlCmd with correct Query ParameterSet parameters' {
            $invokeScriptQueryParameters.Add('Credential', $credential)
            $null = Invoke-SqlScript @invokeScriptQueryParameters

            Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                $Username -eq $mockUsername -and $Password -eq $mockPasswordPlain
            } -Scope It -Times 1
        }
    }

    Context 'Invoke-SqlScript fails to execute the SQL scripts' {
        BeforeAll {
            # Import PowerShell module SqlServer stub cmdlets.
            Import-SqlModuleStub
        }

        AfterAll {
            # Remove PowerShell module SqlServer stub cmdlets.
            Remove-SqlModuleStub
        }

        BeforeEach {
            $errorMessage = 'Failed to run SQL Script'

            Mock -CommandName Import-SqlDscPreferredModule
            Mock -CommandName Invoke-SqlCmd -MockWith {
                throw $errorMessage
            }
        }

        It 'Should throw the correct error from File ParameterSet Invoke-SqlCmd' {
            $null = { Invoke-SqlScript @invokeScriptFileParameters } | Should-Throw -ExceptionMessage $errorMessage
        }

        It 'Should throw the correct error from Query ParameterSet Invoke-SqlCmd' {
            $null = { Invoke-SqlScript @invokeScriptQueryParameters } | Should-Throw -ExceptionMessage $errorMessage
        }
    }

    Context 'Invoke-SqlScript is called with parameter Encrypt' {
        BeforeAll {
            # Import PowerShell module SqlServer stub cmdlets.
            Import-SQLModuleStub

            Mock -CommandName Import-SqlDscPreferredModule
            Mock -CommandName Invoke-SqlCmd
        }

        AfterAll {
            # Remove PowerShell module SqlServer stub cmdlets.
            Remove-SqlModuleStub
        }

        Context 'When using SqlServer module v22.x' {
            BeforeAll {
                Mock -CommandName Get-Command -ParameterFilter {
                    $Name -eq 'Invoke-SqlCmd'
                } -MockWith {
                    return @{
                        Parameters = @{
                            Keys = @('Encrypt')
                        }
                    }
                }
            }

            It 'Should call Invoke-SqlCmd with correct File ParameterSet parameters' {
                $mockInvokeScriptFileParameters = @{
                    ServerInstance = Get-ComputerName
                    InputFile      = 'set.sql'
                    Encrypt        = 'Optional'
                }

                $null = Invoke-SqlScript @mockInvokeScriptFileParameters

                Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                    $Encrypt -eq 'Optional'
                } -Scope It -Times 1
            }

            It 'Should call Invoke-SqlCmd with correct Query ParameterSet parameters' {
                $mockInvokeScriptQueryParameters = @{
                    ServerInstance = Get-ComputerName
                    Query          = 'Test Query'
                    Encrypt        = 'Optional'
                }

                $null = Invoke-SqlScript @mockInvokeScriptQueryParameters

                Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                    $Encrypt -eq 'Optional'
                } -Scope It -Times 1
            }
        }

        Context 'When using SqlServer module v21.x' {
            BeforeAll {
                Mock -CommandName Get-Command -ParameterFilter {
                    $Name -eq 'Invoke-SqlCmd'
                } -MockWith {
                    return @{
                        Parameters = @{
                            Keys = @()
                        }
                    }
                }
            }

            It 'Should call Invoke-SqlCmd with correct File ParameterSet parameters' {
                $mockInvokeScriptFileParameters = @{
                    ServerInstance = Get-ComputerName
                    InputFile      = 'set.sql'
                    Encrypt        = 'Optional'
                }

                $null = Invoke-SqlScript @mockInvokeScriptFileParameters

                Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -notcontains 'Encrypt'
                } -Scope It -Times 1
            }

            It 'Should call Invoke-SqlCmd with correct Query ParameterSet parameters' {
                $mockInvokeScriptQueryParameters = @{
                    ServerInstance = Get-ComputerName
                    Query          = 'Test Query'
                    Encrypt        = 'Optional'
                }

                $null = Invoke-SqlScript @mockInvokeScriptQueryParameters

                Should-Invoke -CommandName Invoke-SqlCmd -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -notcontains 'Encrypt'
                } -Scope It -Times 1
            }
        }
    }
}
