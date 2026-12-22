[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscRsSecureConnection' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Disable-SqlDscRsSecureConnection').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When disabling secure connection successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }
        }

        It 'Should disable secure connection without errors' {
            $null = & ({ $mockCimInstance | Disable-SqlDscRsSecureConnection -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetSecureConnectionLevel' -and
                $Arguments.Level -eq 0
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Disable-SqlDscRsSecureConnection -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When disabling secure connection with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Disable-SqlDscRsSecureConnection -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When disabling secure connection with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }
        }

        It 'Should disable secure connection without confirmation' {
            $null = & ({ $mockCimInstance | Disable-SqlDscRsSecureConnection -Force })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $mockCimInstance | Disable-SqlDscRsSecureConnection -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }
        }

        It 'Should disable secure connection' {
            $null = & ({ Disable-SqlDscRsSecureConnection -Configuration $mockCimInstance -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
