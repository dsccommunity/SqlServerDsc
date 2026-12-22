<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Disconnect-UncPath' -Tag 'DisconnectUncPath' {
    BeforeAll {
        $mockSourcePathUNC = '\\server\share'

        InModuleScope -ScriptBlock {
            # Stubs for cross-platform testing.
            function script:Remove-SmbMapping
            {
                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }
        }

        Mock -CommandName Remove-SmbMapping
    }

    AfterAll {
        InModuleScope -ScriptBlock {
            Remove-Item -Path 'function:/Remove-SmbMapping'
        }
    }

    Context 'When disconnecting from an UNC path' {
        It 'Should call the correct mocks' {
            $disconnectUncPathParameters = @{
                RemotePath = $mockSourcePathUNC
            }

            $null = Disconnect-UncPath @disconnectUncPathParameters

            Should-Invoke -CommandName Remove-SmbMapping -Exactly -Scope It -Times 1
        }
    }
}
