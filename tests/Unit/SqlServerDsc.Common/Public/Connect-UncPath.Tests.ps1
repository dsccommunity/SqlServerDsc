<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Connect-UncPath' -Tag 'ConnectUncPath' {
    BeforeAll {
        $mockSourcePathUNC = '\\server\share'

        $mockShareCredentialUserName = 'COMPANY\SqlAdmin'
        $mockShareCredentialPassword = 'dummyPassW0rd'
        $mockShareCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
            $mockShareCredentialUserName,
            ($mockShareCredentialPassword | ConvertTo-SecureString -AsPlainText -Force)
        )

        $mockFqdnShareCredentialUserName = 'SqlAdmin@company.local'
        $mockFqdnShareCredentialPassword = 'dummyPassW0rd'
        $mockFqdnShareCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
            $mockFqdnShareCredentialUserName,
            ($mockFqdnShareCredentialPassword | ConvertTo-SecureString -AsPlainText -Force)
        )

        InModuleScope -ScriptBlock {
            # Stubs for cross-platform testing.
            function script:New-SmbMapping
            {
                [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingPlainTextForPassword', '', Justification = 'Suppressing this rule because parameter Password is used to mock the real command.')]
                [CmdletBinding()]
                param
                (
                    [Parameter()]
                    [System.String]
                    $RemotePath,

                    [Parameter()]
                    [System.String]
                    $UserName,

                    [Parameter()]
                    [System.String]
                    $Password
                )

                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }

            function script:Remove-SmbMapping
            {
                throw '{0}: StubNotImplemented' -f $MyInvocation.MyCommand
            }
        }

        Mock -CommandName New-SmbMapping -MockWith {
            return @{
                RemotePath = $mockSourcePathUNC
            }
        }
    }

    AfterAll {
        InModuleScope -ScriptBlock {
            Remove-Item -Path 'function:/New-SmbMapping'
            Remove-Item -Path 'function:/Remove-SmbMapping'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Connect-UncPath').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Connect-UncPath'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-RemotePath] <string> [[-SourceCredential] <pscredential>] [-PassThru] [<CommonParameters>]'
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
            $mockOutputTypes = @((Get-Command -Name 'Connect-UncPath').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When connecting to a UNC path without credentials (using current credentials)' {
        It 'Should call the correct mocks' {
            $connectUncPathParameters = @{
                RemotePath = $mockSourcePathUNC
            }

            $null = Connect-UncPath @connectUncPathParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName New-SmbMapping -Exactly -ParameterFilter {
                <#
                    Due to issue https://github.com/pester/Pester/issues/1542
                    we must use `$null -ne $UserName` instead of
                    `$PSBoundParameters.ContainsKey('UserName') -eq $false`.
                #>
                $RemotePath -eq $mockSourcePathUNC `
                    -and $null -eq $UserName
            } -Scope It -Times 1
        }
    }

    Context 'When connecting to a UNC path with specific credentials' {
        It 'Should call the correct mocks' {
            $connectUncPathParameters = @{
                RemotePath       = $mockSourcePathUNC
                SourceCredential = $mockShareCredential
            }

            $null = Connect-UncPath @connectUncPathParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName New-SmbMapping -Exactly -ParameterFilter {
                $RemotePath -eq $mockSourcePathUNC `
                    -and $UserName -eq $mockShareCredentialUserName
            } -Scope It -Times 1
        }
    }

    Context 'When connecting using Fully Qualified Domain Name (FQDN)' {
        It 'Should call the correct mocks' {
            $connectUncPathParameters = @{
                RemotePath       = $mockSourcePathUNC
                SourceCredential = $mockFqdnShareCredential
            }

            $null = Connect-UncPath @connectUncPathParameters -ErrorAction 'Stop'

            Should-Invoke -CommandName New-SmbMapping -Exactly -ParameterFilter {
                $RemotePath -eq $mockSourcePathUNC `
                    -and $UserName -eq $mockFqdnShareCredentialUserName
            } -Scope It -Times 1
        }
    }

    Context 'When connecting to a UNC path and using parameter PassThru' {
        It 'Should return the correct MSFT_SmbMapping object' {
            $connectUncPathParameters = @{
                RemotePath       = $mockSourcePathUNC
                SourceCredential = $mockShareCredential
                PassThru         = $true
            }

            $connectUncPathResult = Connect-UncPath @connectUncPathParameters
            $connectUncPathResult.RemotePath | Should-Be $mockSourcePathUNC
        }
    }
}
