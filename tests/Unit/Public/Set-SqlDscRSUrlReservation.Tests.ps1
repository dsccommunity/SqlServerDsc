[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSUrlReservation' -Tag 'Public' {
    Context 'When the current configuration cannot be read' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                throw 'Lookup failed'
            }
            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should stop before making changes' {
            $null = { Set-SqlDscRSUrlReservation -Configuration $mockConfiguration -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Remove-SqlDscRSUrlReservation
            Should-NotInvoke -CommandName Add-SqlDscRSUrlReservation
        }
    }

    Context 'When removing an existing reservation fails' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    Application = @('ReportServerWebService')
                    UrlString   = @('https://+:443')
                }
            }
            Mock -CommandName Remove-SqlDscRSUrlReservation -MockWith {
                throw 'Removal failed'
            }
            Mock -CommandName Add-SqlDscRSUrlReservation
        }

        It 'Should stop before adding a replacement' {
            $null = { Set-SqlDscRSUrlReservation -Configuration $mockConfiguration -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false } |
                Should-Throw -ExceptionMessage 'Removal failed'

            Should-NotInvoke -CommandName Add-SqlDscRSUrlReservation
        }
    }

    Context 'When removing an existing reservation fails during recreation' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    Application = @('ReportServerWebService')
                    UrlString   = @('https://+:443')
                }
            }
            Mock -CommandName Remove-SqlDscRSUrlReservation -MockWith {
                throw 'Removal failed'
            }
            Mock -CommandName Add-SqlDscRSUrlReservation
        }

        It 'Should stop before adding a replacement' {
            $null = { Set-SqlDscRSUrlReservation -Configuration $mockConfiguration -RecreateExisting -Confirm:$false } |
                Should-Throw -ExceptionMessage 'Removal failed'

            Should-NotInvoke -CommandName Add-SqlDscRSUrlReservation
        }
    }

    Context 'When adding the new reservation fails' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            Mock -CommandName Get-SqlDscRSUrlReservation
            Mock -CommandName Add-SqlDscRSUrlReservation -MockWith {
                throw 'Add failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscRSUrlReservation -Configuration $mockConfiguration -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false } |
                Should-Throw -ExceptionMessage 'Add failed'
        }
    }

    Context 'When validating parameter sets' {
        BeforeAll {
            $command = Get-Command -Name 'Set-SqlDscRSUrlReservation'
        }

        It 'Should have the correct parameters in parameter set Set' {
            $expectedParameters = '-Configuration <Object> -Application <string> -UrlString <string[]> [-Lcid <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'

            $result = $command.ParameterSets |
                Where-Object -FilterScript { $_.Name -eq 'Set' } |
                Select-Object -Property @{
                    Name       = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }

            $result.ParameterListAsString | Should-Be $expectedParameters
        }

        It 'Should have the correct parameters in parameter set Recreate' {
            $expectedParameters = '-Configuration <Object> -RecreateExisting [-Lcid <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'

            $result = $command.ParameterSets |
                Where-Object -FilterScript { $_.Name -eq 'Recreate' } |
                Select-Object -Property @{
                    Name       = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }

            $result.ParameterListAsString | Should-Be $expectedParameters
        }

        It 'Should have Set as the default parameter set' {
            $command.DefaultParameterSet | Should-Be 'Set'
        }
    }

    Context 'When setting URL reservations with no changes needed' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'https://+:443')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not add or remove any URLs when current matches desired' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When adding new URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add the new URL' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When removing existing URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'https://+:443')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should remove the URL not in the desired list' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When both adding and removing URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'http://+:8080')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add new and remove old URLs' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'http://+:8080'
            } -Times 1
        }
    }

    Context 'When using PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force -PassThru

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should pass Lcid to Add-SqlDscRSUrlReservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Lcid 1031 -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Lcid -eq 1031
            } -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation
            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -WhatIf

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should set URL reservations' {
            $null = & ({ Set-SqlDscRSUrlReservation -Configuration $mockCimInstance -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force })

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
        }
    }

    Context 'When no current reservations exist for application' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebApp')
                    UrlString   = @('http://+:80')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add all specified URLs' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 2
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When current reservations is null' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = $null
                    UrlString   = $null
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add all specified URLs' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When using RecreateExisting with multiple applications' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService', 'ReportServerWebApp', 'ReportServerWebApp')
                    UrlString   = @('http://+:80', 'https://+:443', 'http://+:80', 'https://+:443')
                    Account     = @('NT SERVICE\SSRS', 'NT SERVICE\SSRS', 'NT SERVICE\SSRS', 'NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should remove and re-add all existing URL reservations' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Scope It -Times 4
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Scope It -Times 4
        }

        It 'Should remove each URL reservation before re-adding' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1
        }

        It 'Should re-add each URL reservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1
        }
    }

    Context 'When using RecreateExisting with custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                    Account     = @('NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should pass Lcid to Add-SqlDscRSUrlReservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Lcid 1031 -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Lcid -eq 1031
            } -Times 1
        }
    }

    Context 'When using RecreateExisting with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                    Account     = @('NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force -PassThru

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using RecreateExisting with no existing reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                    Account     = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When using RecreateExisting with WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation
            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -WhatIf

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When using RecreateExisting with null reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = $null
                    UrlString   = $null
                    Account     = $null
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }
}
