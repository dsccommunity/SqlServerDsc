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
