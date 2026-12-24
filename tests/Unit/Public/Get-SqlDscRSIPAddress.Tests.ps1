[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSIPAddress' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSIPAddress').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSIPAddress'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscRSIPAddress'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSIPAddress').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('ReportServerIPAddress[]') -IgnoreOrder
        }
    }

    Context 'When getting IP addresses successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    IPAddress     = @('0.0.0.0', '192.168.1.1', '::')
                    IPVersion     = @('V4', 'V4', 'V6')
                    IsDhcpEnabled = @($false, $true, $false)
                }
            }
        }

        It 'Should return IP addresses as ReportServerIPAddress objects' {
            $result = $mockCimInstance | Get-SqlDscRSIPAddress

            $result | Should-BeCollection -Count 3
            $result[0].IPAddress | Should-Be '0.0.0.0'
            $result[0].IPVersion | Should-Be 'V4'
            $result[0].IsDhcpEnabled | Should-BeFalse
            $result[1].IPAddress | Should-Be '192.168.1.1'
            $result[1].IPVersion | Should-Be 'V4'
            $result[1].IsDhcpEnabled | Should-BeTrue
            $result[2].IPAddress | Should-Be '::'
            $result[2].IPVersion | Should-Be 'V6'
            $result[2].IsDhcpEnabled | Should-BeFalse

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListIPAddresses'
            } -Times 1
        }
    }

    Context 'When there are no IP addresses' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    IPAddress     = @()
                    IPVersion     = @()
                    IsDhcpEnabled = @()
                }
            }
        }

        It 'Should return an empty result' {
            $result = $mockCimInstance | Get-SqlDscRSIPAddress

            $result | Should-BeFalsy

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method ListIPAddresses() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Get-SqlDscRSIPAddress } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSIP0001,Get-SqlDscRSIPAddress'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    IPAddress     = @('0.0.0.0')
                    IPVersion     = @('V4')
                    IsDhcpEnabled = @($false)
                }
            }
        }

        It 'Should get IP addresses' {
            $result = Get-SqlDscRSIPAddress -Configuration $mockCimInstance

            $result | Should-BeCollection -Count 1
            $result[0].IPAddress | Should-Be '0.0.0.0'
            $result[0].IPVersion | Should-Be 'V4'
            $result[0].IsDhcpEnabled | Should-BeFalse

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
