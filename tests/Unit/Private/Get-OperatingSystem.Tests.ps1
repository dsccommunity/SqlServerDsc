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
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-OperatingSystem').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-OperatingSystem').OutputType.Name)
                $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

                Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
            }
        }
    }

    Context 'When the CIM query fails' {
        BeforeAll {
            $mockAccessError = [System.Management.Automation.ErrorRecord]::new(
                [System.UnauthorizedAccessException]::new('Cannot read Win32_OperatingSystem.'),
                'CimAccessDenied',
                [System.Management.Automation.ErrorCategory]::PermissionDenied,
                'Win32_OperatingSystem'
            )
            Mock -CommandName Get-CimInstance -MockWith {
                throw $mockAccessError
            }
        }

        It 'Should propagate the failure' {
            $errorRecord = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Get-OperatingSystem -ErrorAction 'Stop' } |
                    Should-Throw -FullyQualifiedErrorId 'CimAccessDenied,Get-OperatingSystem'
            }

            $errorRecord.Exception | Should-BeSame $mockAccessError.Exception
            $errorRecord.CategoryInfo.Category | Should-Be 'PermissionDenied'
            $errorRecord.TargetObject | Should-Be 'Win32_OperatingSystem'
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
                Set-StrictMode -Version 1.0
                $result = Get-OperatingSystem

                $result | Should-BeTruthy
                $result.OSLanguage | Should-Be 1033
                $result.Caption | Should-Be 'Microsoft Windows Server 2022'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                $ClassName -eq 'Win32_OperatingSystem' -and
                $Namespace -eq 'root/cimv2'
            } -Times 1 -Scope It
        }
    }

    Context 'When failing to get the operating system' {
        BeforeAll {
            Mock -CommandName Get-CimInstance
        }

        It 'Should report a missing operating system instance' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $script:localizedData.Get_OperatingSystem_FailedToGet
                $expectedError = @{
                    FullyQualifiedErrorId = 'GOS0001,Get-OperatingSystem'
                    ExceptionMessage      = $expectedMessage
                }

                Set-StrictMode -Version 1.0
                $null = { Get-OperatingSystem -ErrorAction 'Stop' } | Should-Throw @expectedError
            }
        }
    }

    BeforeDiscovery {
        $missingLanguageCases = @(
            @{ OperatingSystem = [PSCustomObject] @{ Caption = 'Windows Server' }; Description = 'absent' }
            @{ OperatingSystem = [PSCustomObject] @{ OSLanguage = $null }; Description = 'null' }
            @{ OperatingSystem = [PSCustomObject] @{ OSLanguage = 0 }; Description = 'zero' }
        )
    }

    Context 'When OSLanguage is <Description>' -ForEach $missingLanguageCases {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith { return $OperatingSystem }
        }

        It 'Should report a missing operating system language' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $script:localizedData.Get_OperatingSystem_MissingLanguage
                $expectedError = @{
                    FullyQualifiedErrorId = 'GOS0002,Get-OperatingSystem'
                    ExceptionMessage      = $expectedMessage
                }

                Set-StrictMode -Version 1.0
                $null = { Get-OperatingSystem -ErrorAction 'Stop' } | Should-Throw @expectedError
            }
        }
    }
}
