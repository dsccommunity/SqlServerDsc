<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Test-ActiveNode' -Tag 'TestActiveNode' {
    BeforeAll {
        $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-ActiveNode').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-ActiveNode'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [<CommonParameters>]'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Test-ActiveNode').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }

    Context 'When function is executed on a standalone instance' {
        BeforeAll {
            $mockServerObject.IsMemberOfWsfcCluster = $false
        }

        It 'Should return $true' {
            Test-ActiveNode -ServerObject $mockServerObject | Should-BeTrue
        }
    }

    Context 'When function is executed on a failover cluster instance (FCI)' {
        BeforeAll {
            $mockServerObject.IsMemberOfWsfcCluster = $true
        }

        It 'Should return <Result> when the node name is <ComputerNamePhysicalNetBIOS>' -ForEach @(
            @{
                ComputerNamePhysicalNetBIOS = Get-ComputerName
                Result                      = $true
            },
            @{
                ComputerNamePhysicalNetBIOS = 'AnotherNode'
                Result                      = $false
            }
        ) {
            $mockServerObject.ComputerNamePhysicalNetBIOS = $ComputerNamePhysicalNetBIOS

            Test-ActiveNode -ServerObject $mockServerObject | Should-Be $Result
        }
    }
}
