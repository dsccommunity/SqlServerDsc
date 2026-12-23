[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    InModuleScope -ScriptBlock {
        <#
            Stub for Get-CimInstance since it doesn't exist on macOS and
            we need to be able to mock it.
        #>
        function script:Get-CimInstance
        {
            param
            (
                [System.String]
                $ClassName,

                [System.String]
                $Namespace,

                [System.String]
                $ErrorAction
            )

            $PSCmdlet.ThrowTerminatingError(
                [System.Management.Automation.ErrorRecord]::new(
                    'StubNotImplemented',
                    'StubCalledError',
                    [System.Management.Automation.ErrorCategory]::InvalidOperation,
                    $MyInvocation.MyCommand
                )
            )
        }
    }
}

AfterAll {
    InModuleScope -ScriptBlock {
        Remove-Item -Path 'function:script:Get-CimInstance' -Force -ErrorAction SilentlyContinue
    }
}

Describe 'Get-OperatingSystem' -Tag 'Private' {
    Context 'When the CIM query fails' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-OperatingSystem } |
                    Should-Throw -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When getting the operating system successfully' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                return [PSCustomObject] @{
                    OSLanguage    = 1033
                    Caption       = 'Microsoft Windows Server 2022'
                    OSArchitecture = '64-bit'
                }
            }
        }

        It 'Should return the operating system CIM instance' {
            InModuleScope -ScriptBlock {
                $result = Get-OperatingSystem

                $result | Should-BeTruthy
                $result.OSLanguage | Should-Be 1033
                $result.Caption | Should-Be 'Microsoft Windows Server 2022'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                $ClassName -eq 'Win32_OperatingSystem' -and
                $Namespace -eq 'root/cimv2'
            } -Times 1
        }
    }

    Context 'When failing to get the operating system' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                return $null
            }
        }

        It 'Should throw a terminating error' {
            InModuleScope -ScriptBlock {
                $null = { Get-OperatingSystem } | Should-Throw -FullyQualifiedErrorId 'GOS0001,Get-OperatingSystem'
            }
        }
    }
}
