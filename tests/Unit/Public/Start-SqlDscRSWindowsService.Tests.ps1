[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Start-SqlDscRSWindowsService' {
    Context 'When the service state cannot be determined' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            Mock -CommandName Get-RSServiceState -MockWith {
                throw 'Lookup failed'
            }
            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should stop before changing the service state' {
            $null = { Start-SqlDscRSWindowsService -Configuration $mockConfiguration -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'

            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Start-SqlDscRSWindowsService').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Start-SqlDscRSWindowsService'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Start-SqlDscRSWindowsService'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Start-SqlDscRSWindowsService').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }
    }

    Context 'When starting Windows service successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName            = 'SSRS'
                IsWindowsServiceEnabled = $false
                IsWebServiceEnabled     = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }

            Mock -CommandName Get-RSServiceState -MockWith {
                return @{
                    EnableWindowsService = $true
                    EnableWebService     = $true
                    EnableReportManager  = $true
                }
            }
        }

        It 'Should start Windows service without errors' {
            $null = & ({ $mockCimInstance | Start-SqlDscRSWindowsService -Confirm:$false })

            Should-Invoke -CommandName Get-RSServiceState -Exactly -ParameterFilter {
                $EnableWindowsService -eq $true
            } -Times 1

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetServiceState' -and
                $Arguments.EnableWindowsService -eq $true
            } -Times 1
        }

        It 'Should not return anything' {
            $result = $mockCimInstance | Start-SqlDscRSWindowsService -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When starting Windows service with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName            = 'SSRS'
                IsWindowsServiceEnabled = $false
                IsWebServiceEnabled     = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }

            Mock -CommandName Get-RSServiceState -MockWith {
                return @{
                    EnableWindowsService = $true
                    EnableWebService     = $true
                    EnableReportManager  = $true
                }
            }
        }

        It 'Should start Windows service without confirmation' {
            $null = & ({ $mockCimInstance | Start-SqlDscRSWindowsService -Force })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName            = 'SSRS'
                IsWindowsServiceEnabled = $false
                IsWebServiceEnabled     = $true
            }

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Get-RSServiceState
        }

        It 'Should not call Invoke-RsCimMethod' {
            $mockCimInstance | Start-SqlDscRSWindowsService -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
            Should-Invoke -CommandName Get-RSServiceState -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName            = 'SSRS'
                IsWindowsServiceEnabled = $false
                IsWebServiceEnabled     = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT = 0
                }
            }

            Mock -CommandName Get-RSServiceState -MockWith {
                return @{
                    EnableWindowsService = $true
                    EnableWebService     = $true
                    EnableReportManager  = $true
                }
            }
        }

        It 'Should start Windows service' {
            $null = & ({ Start-SqlDscRSWindowsService -Configuration $mockCimInstance -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-RSServiceState -MockWith {
                return @{
                    EnableWindowsService = $true
                    EnableWebService     = $true
                    EnableReportManager  = $true
                }
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetServiceState() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Start-SqlDscRSWindowsService -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSRSWS0001,Start-SqlDscRSWindowsService'
        }
    }
}
