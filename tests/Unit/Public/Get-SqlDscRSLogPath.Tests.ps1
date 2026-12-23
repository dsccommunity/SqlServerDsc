[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSLogPath' {
    Context 'When a piped configuration lookup fails before another instance' {
        BeforeAll {
            $configurations = @(
                [PSCustomObject] @{ InstanceName = 'SSRS' }
                [PSCustomObject] @{ InstanceName = 'PBIRS' }
            )

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $InstanceName -eq 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{ ErrorDumpDirectory = 'C:\PBIRS\LogFiles' }
            } -ParameterFilter {
                $InstanceName -eq 'PBIRS' -and $RegistryOnly
            }
        }

        It 'Should preserve the read error and return the next instance log path' {
            $records = @($configurations | Get-SqlDscRSLogPath -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-Be 'C:\PBIRS\LogFiles'
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.Message | Should-Be 'Access denied'
        }

        It 'Should stop before the next instance with ErrorAction Stop' {
            $failure = $null
            $result = $null

            try
            {
                $result = $configurations | Get-SqlDscRSLogPath -ErrorAction 'Stop'
            }
            catch [System.UnauthorizedAccessException]
            {
                $failure = $_
            }

            $failure.Exception.Message | Should-Be 'Access denied'
            $result | Should-BeNull

            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration -ParameterFilter {
                $InstanceName -eq 'PBIRS'
            }
        }
    }

    Context 'When parameter validation' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByInstanceName'
                ExpectedParameters = '-InstanceName <string> [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'ByConfiguration'
                ExpectedParameters = '-Configuration <Object> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscRSLogPath').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have InstanceName as a mandatory parameter in the ByInstanceName parameter set' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscRSLogPath').Parameters['InstanceName']

            $parameterInfo.Attributes.Where({$_.ParameterSetName -eq 'ByInstanceName'}).Mandatory | Should-BeTrue
        }

        It 'Should have Configuration as a mandatory parameter in the ByConfiguration parameter set' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscRSLogPath').Parameters['Configuration']

            $parameterInfo.Attributes.Where({$_.ParameterSetName -eq 'ByConfiguration'}).Mandatory | Should-BeTrue
        }

        It 'Should accept Configuration parameter from pipeline' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscRSLogPath').Parameters['Configuration']

            $parameterInfo.Attributes.ValueFromPipeline | Should-ContainCollection $true
        }
    }

    Context 'When the Reporting Services instance is found' {
        BeforeAll {
            $mockLogPath = 'C:\Program Files\SSRS\SSRS\LogFiles'

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    InstallFolder      = 'C:\Program Files\SSRS'
                    ErrorDumpDirectory = $mockLogPath
                    ServiceName        = 'SQLServerReportingServices'
                }
            }
        }

        It 'Should return the log file path' {
            $result = Get-SqlDscRSLogPath -InstanceName 'SSRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Reporting Services instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return $null
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'NonExistent' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0001*'

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }

    Context 'When the ErrorDumpDirectory is empty' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    InstallFolder      = 'C:\Program Files\SSRS'
                    ErrorDumpDirectory = $null
                    ServiceName        = 'SQLServerReportingServices'
                }
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'SSRS' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0002*'

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting log path for Power BI Report Server' {
        # cSpell: ignore PBIRS
        BeforeAll {
            $mockLogPath = 'C:\Program Files\PBIRS\PBIRS\LogFiles'

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'PBIRS'
                    InstallFolder      = 'C:\Program Files\PBIRS'
                    ErrorDumpDirectory = $mockLogPath
                    ServiceName        = 'PowerBIReportServer'
                }
            }
        }

        It 'Should return the log file path for PBIRS' {
            $result = Get-SqlDscRSLogPath -InstanceName 'PBIRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }

    Context 'When passing configuration via pipeline' {
        BeforeAll {
            $mockLogPath = 'C:\Program Files\SSRS\SSRS\LogFiles'

            $mockConfiguration = [PSCustomObject]@{
                InstanceName       = 'SSRS'
                InstallFolder      = 'C:\Program Files\SSRS'
                ErrorDumpDirectory = $mockLogPath
                ServiceName        = 'SQLServerReportingServices'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    InstallFolder      = 'C:\Program Files\SSRS'
                    ErrorDumpDirectory = $mockLogPath
                    ServiceName        = 'SQLServerReportingServices'
                }
            }
        }

        It 'Should return the log file path when piping configuration' {
            $result = $mockConfiguration | Get-SqlDscRSLogPath

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }

        It 'Should work with Configuration parameter passed directly' {
            $result = Get-SqlDscRSLogPath -Configuration $mockConfiguration

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }
}
