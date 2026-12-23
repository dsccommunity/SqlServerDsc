[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSLogPath' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.SSRS\CPE'

        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            return @{
                InstanceName = $InstanceName
                InstanceId   = 'MSRS13.SSRS'
            }
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw [System.UnauthorizedAccessException]::new('Unexpected registry read')
        }
    }

    Context 'When a piped configuration lookup fails before another instance' {
        BeforeAll {
            $configurations = @(
                [PSCustomObject] @{ InstanceName = 'SSRS' }
                [PSCustomObject] @{ InstanceName = 'PBIRS' }
            )

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = $InstanceName }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\SSRS\CPE'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'C:\PBIRS\LogFiles'
            } -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\PBIRS\CPE'
            }
        }

        It 'Should preserve the read error and return the next instance log path' {
            $records = @($configurations | Get-SqlDscRSLogPath -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-Be 'C:\PBIRS\LogFiles'
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.Message | Should-Be 'Access denied'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 2 -Scope It -ParameterFilter {
                $Name -eq 'ErrorDumpDir'
            }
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

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'ErrorDumpDir' -and $Path -like '*\SSRS\CPE'
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance -ParameterFilter {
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

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockLogPath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'ErrorDumpDir' -and $AllowMissing
            }
        }

        It 'Should return the log file path' {
            $result = Get-SqlDscRSLogPath -InstanceName 'SSRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Reporting Services instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'NonExistent' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0001*'

            Should-NotInvoke -CommandName Get-RegistryPropertyValue

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When the ErrorDumpDirectory is empty' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Name -eq 'ErrorDumpDir'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'SSRS' -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'GSRSLP0002*'

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting log path for Power BI Report Server' {
        # cSpell: ignore PBIRS
        BeforeAll {
            $mockLogPath = 'C:\Program Files\PBIRS\PBIRS\LogFiles'

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = 'PBIRS' }
            } -ParameterFilter {
                $InstanceName -eq 'PBIRS' -and $ServiceType -eq 'ReportingServices'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockLogPath
            } -ParameterFilter {
                $Path -like '*\PBIRS\CPE' -and $Name -eq 'ErrorDumpDir' -and $AllowMissing
            }
        }

        It 'Should return the log file path for PBIRS' {
            $result = Get-SqlDscRSLogPath -InstanceName 'PBIRS'

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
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

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockLogPath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'ErrorDumpDir' -and $AllowMissing
            }
        }

        It 'Should return the log file path when piping configuration' {
            $result = $mockConfiguration | Get-SqlDscRSLogPath

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }

        It 'Should work with Configuration parameter passed directly' {
            $result = Get-SqlDscRSLogPath -Configuration $mockConfiguration

            $result | Should-Be $mockLogPath

            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }
}
