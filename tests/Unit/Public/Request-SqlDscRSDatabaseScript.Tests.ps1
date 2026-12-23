[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    <#
        Stub function for Get-Service when running on non-Windows platforms.
        This allows the mock to work correctly on macOS and Linux.
    #>
    if (-not ($IsWindows -or $PSVersionTable.PSVersion.Major -le 5))
    {
        InModuleScope -ModuleName $script:moduleName -ScriptBlock {
            function script:Get-Service
            {
                param
                (
                    [Parameter()]
                    [System.String]
                    $Name,

                    [Parameter()]
                    [System.String]
                    $ErrorAction
                )
            }
        }
    }
}

Describe 'Request-SqlDscRSDatabaseScript' {
    Context 'When the service lookup fails' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'ReportServer'
            }
            Mock -CommandName Get-Service -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Request-SqlDscRSDatabaseScript -Configuration $mockConfiguration -DatabaseName 'ReportServer' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the operating system language lookup fails' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'ReportServer'
            }
            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{ Status = 'Running' }
            }
            Mock -CommandName Get-OperatingSystem -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Request-SqlDscRSDatabaseScript -Configuration $mockConfiguration -DatabaseName 'ReportServer' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [-DatabaseName] <string> [[-Lcid] <int>] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Request-SqlDscRSDatabaseScript').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When generating database creation script with default parameters' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'CREATE DATABASE [ReportServer]'
                }
            }

            Mock -CommandName Get-OperatingSystem -MockWith {
                return [PSCustomObject] @{
                    OSLanguage = 1033
                }
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Running'
                }
            }
        }

        It 'Should generate script without errors' {
            $null = & ({ $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseCreationScript' -and
                $Arguments.DatabaseName -eq 'ReportServer' -and
                $Arguments.IsSharePointMode -eq $false -and
                $Arguments.Lcid -eq 1033
            } -Times 1
        }

        It 'Should return the script as a string' {
            $result = $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer'

            $result | Should-Be 'CREATE DATABASE [ReportServer]'
        }
    }

    Context 'When generating database creation script with explicit Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'CREATE DATABASE [ReportServer]'
                }
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Running'
                }
            }
        }

        It 'Should use the specified Lcid' {
            $null = & ({ $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' -Lcid 1053 })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Lcid -eq 1053
            } -Times 1
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'CREATE DATABASE [ReportServer]'
                }
            }

            Mock -CommandName Get-OperatingSystem -MockWith {
                return [PSCustomObject] @{
                    OSLanguage = 1033
                }
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Running'
                }
            }
        }

        It 'Should generate script' {
            $null = & ({ Request-SqlDscRSDatabaseScript -Configuration $mockCimInstance -DatabaseName 'ReportServer' })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method GenerateDatabaseCreationScript() failed with an error.'
            }

            Mock -CommandName Get-OperatingSystem -MockWith {
                return [PSCustomObject] @{
                    OSLanguage = 1033
                }
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Running'
                }
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' } | Should-Throw -FullyQualifiedErrorId 'RSRDBS0001,Request-SqlDscRSDatabaseScript'
        }
    }

    Context 'When the Reporting Services service is not running' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Stopped'
                }
            }
        }

        It 'Should throw a terminating error with the correct error ID' {
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' } | Should-Throw -FullyQualifiedErrorId 'RSRDBS0002,Request-SqlDscRSDatabaseScript'
        }
    }

    Context 'When the Reporting Services service does not exist' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            Mock -CommandName Get-Service -MockWith {
                return $null
            }
        }

        It 'Should throw a terminating error with the correct error ID' {
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' } | Should-Throw -FullyQualifiedErrorId 'RSRDBS0002,Request-SqlDscRSDatabaseScript'
        }
    }
}
