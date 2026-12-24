[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSAccessible' {
    Context 'When the request fails before connecting' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw 'Request configuration failed'
            }
        }

        It 'Should report the failure and return false' {
            $mockResult = @(Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Request configuration failed'
            $mockResult[1] | Should-BeFalse
        }
    }

    Context 'When the retry delay fails' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw [System.Net.WebException]::new('Unavailable')
            }
            Mock -CommandName Start-Sleep -MockWith {
                throw 'Retry interrupted'
            }
        }

        It 'Should report the failure and return false' {
            $mockResult = @(Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Retry interrupted'
            $mockResult[1] | Should-BeFalse
        }
    }

    Context 'When the request fails before connecting in detailed mode' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw 'Request configuration failed'
            }
        }

        It 'Should report the failure and return no site records' {
            $mockResult = @(Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -Detailed -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Request configuration failed'
        }
    }

    Context 'When the retry delay fails in detailed mode' {
        BeforeAll {
            Mock -CommandName Invoke-WebRequest -MockWith {
                throw [System.Net.WebException]::new('Unavailable')
            }
            Mock -CommandName Start-Sleep -MockWith {
                throw 'Retry interrupted'
            }
        }

        It 'Should report the failure and return no site records' {
            $mockResult = @(Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -Detailed -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Retry interrupted'
        }
    }

    BeforeAll {
        # Mock Start-Sleep to avoid actual sleeping during tests
        Mock -CommandName Start-Sleep
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Test-SqlDscRSAccessible').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscRSAccessible'
                MockParameterSetName   = 'Configuration'
                MockExpectedParameters = '-Configuration <Object> [-ServerName <string>] [-TimeoutSeconds <int>] [-RetryIntervalSeconds <int>] [-Detailed] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Test-SqlDscRSAccessible'
                MockParameterSetName   = 'Uri'
                MockExpectedParameters = '[-ReportServerUri <string>] [-ReportsUri <string>] [-TimeoutSeconds <int>] [-RetryIntervalSeconds <int>] [-Detailed] [<CommonParameters>]'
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

        It 'Should use Configuration as the default parameter set' {
            (Get-Command -Name 'Test-SqlDscRSAccessible').DefaultParameterSet | Should-Be 'Configuration'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Test-SqlDscRSAccessible'
                MockParameterSetName           = 'Configuration'
                MockExpectedPipelineParameters = @('Configuration')
            }
            @{
                MockCommandName                = 'Test-SqlDscRSAccessible'
                MockParameterSetName           = 'Uri'
                MockExpectedPipelineParameters = @()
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

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Test-SqlDscRSAccessible'
                MockParameterName = 'RetryIntervalSeconds'
                MockMinimum       = 1
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscRSAccessible').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Boolean', 'System.Management.Automation.PSCustomObject[]')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When using the Uri parameter set' {
        Context 'When ReportServerUri is specified and site is accessible' {
            BeforeAll {
                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return $true and call Invoke-WebRequest with correct parameters' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer'

                $result | Should-BeTrue

                Should-Invoke -CommandName Invoke-WebRequest -ParameterFilter {
                    $Uri -eq 'http://localhost/ReportServer' -and
                    $UseDefaultCredentials -eq $true -and
                    $UseBasicParsing -eq $true
                }
            }
        }

        Context 'When ReportsUri is specified and site is accessible' {
            BeforeAll {
                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return $true' {
                $result = Test-SqlDscRSAccessible -ReportsUri 'http://localhost/Reports'

                $result | Should-BeTrue
            }
        }

        Context 'When both URIs are specified and both sites are accessible' {
            BeforeAll {
                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return $true' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -ReportsUri 'http://localhost/Reports'

                $result | Should-BeTrue
            }
        }

        Context 'When site returns HTTP 5xx server error (transient error)' {
            BeforeAll {
                $mockException = [System.Net.WebException]::new('The remote server returned an error: (503) Service Unavailable.')

                # Create a mock response with a 503 status code
                $mockResponse = [PSCustomObject] @{
                    StatusCode = 503
                }

                $mockException | Add-Member -NotePropertyName 'Response' -NotePropertyValue $mockResponse -Force

                Mock -CommandName Invoke-WebRequest -MockWith {
                    throw $mockException
                }
            }

            It 'Should return $false after exhausting retries (5xx errors are retried)' {
                # With TimeoutSeconds=5 and RetryIntervalSeconds=1, we get 5 retries
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeFalse

                # Should have retried multiple times (5 retries for TimeoutSeconds=5)
                Should-Invoke -CommandName Invoke-WebRequest -Times 5
                Should-Invoke -CommandName Start-Sleep -Times 4
            }
        }

        Context 'When site returns HTTP 4xx client error' {
            BeforeAll {
                $mockException = [System.Net.WebException]::new('The remote server returned an error: (404) Not Found.')

                # Create a mock response with a 404 status code
                $mockResponse = [PSCustomObject] @{
                    StatusCode = 404
                }

                $mockException | Add-Member -NotePropertyName 'Response' -NotePropertyValue $mockResponse -Force

                Mock -CommandName Invoke-WebRequest -MockWith {
                    throw $mockException
                }
            }

            It 'Should return $false immediately without retrying (4xx errors are not retried)' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeFalse

                # Should NOT have retried (4xx errors break immediately)
                Should-Invoke -CommandName Invoke-WebRequest -Times 1
                Should-Invoke -CommandName Start-Sleep -Times 0
            }
        }

        Context 'When Detailed switch is specified' {
            BeforeAll {
                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return a detailed object' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -ReportsUri 'http://localhost/Reports' -Detailed

                Should-HaveType -Actual $result -Expected ([System.Object])

                $result | Should-BeCollection -Count 2

                Should-HaveType -Actual $result[0] -Expected ([System.Management.Automation.PSCustomObject])
                Should-HaveType -Actual $result[1] -Expected ([System.Management.Automation.PSCustomObject])

                $reportServerResult = $result | Where-Object -FilterScript { $_.Site -eq 'ReportServerWebService' }
                $reportServerResult.Accessible | Should-BeTrue
                $reportServerResult.StatusCode | Should-Be 200
                $reportServerResult.Uri | Should-Be 'http://localhost/ReportServer'

                $reportsResult = $result | Where-Object -FilterScript { $_.Site -eq 'ReportServerWebApp' }
                $reportsResult.Accessible | Should-BeTrue
                $reportsResult.StatusCode | Should-Be 200
                $reportsResult.Uri | Should-Be 'http://localhost/Reports'
            }
        }
    }

    Context 'When using the Configuration parameter set' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName                  = 'SSRS'
                VirtualDirectoryReportServer  = 'ReportServer'
                VirtualDirectoryReportManager = 'Reports'
            }
        }

        Context 'When no URL reservations exist' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation
                Mock -CommandName Invoke-WebRequest
            }

            It 'Should report the missing reservations and return false' {
                $mockResult = @($mockCimInstance | Test-SqlDscRSAccessible -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 2
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[0].FullyQualifiedErrorId | Should-Be 'TSRSA0001,Test-SqlDscRSAccessible'
                $mockResult[1] | Should-BeFalse
                Should-NotInvoke -CommandName Invoke-WebRequest
            }

            It 'Should throw the reservation error with ErrorAction Stop' {
                $null = { $mockCimInstance | Test-SqlDscRSAccessible -ErrorAction 'Stop' } |
                    Should-Throw -FullyQualifiedErrorId 'TSRSA0001,Test-SqlDscRSAccessible'
            }
        }

        Context 'When URL reservation discovery fails' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    throw 'Access denied'
                }

                Mock -CommandName Invoke-WebRequest
            }

            It 'Should return false for an explicitly bound configuration and site' {
                $mockResult = @(Test-SqlDscRSAccessible -Configuration $mockCimInstance -Site 'ReportServerWebService' -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 2
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[0].Exception.Message | Should-Be 'Access denied'
                $mockResult[1] | Should-BeFalse
                Should-NotInvoke -CommandName Invoke-WebRequest
            }

            It 'Should omit Boolean output in detailed mode' {
                $mockResult = @($mockCimInstance | Test-SqlDscRSAccessible -Detailed -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 1
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[0].Exception.Message | Should-Be 'Access denied'
                Should-NotInvoke -CommandName Invoke-WebRequest
            }
        }

        Context 'When only the first configuration lookup fails' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    if ($Configuration.InstanceName -eq 'Unavailable')
                    {
                        throw 'Access denied'
                    }

                    return @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('http://+:80')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{ StatusCode = 200 }
                }
            }

            It 'Should return false then true and only request the second site' {
                $mockUnavailableInstance = [PSCustomObject] @{ InstanceName = 'Unavailable' }

                $mockResult = @($mockUnavailableInstance, $mockCimInstance | Test-SqlDscRSAccessible -ServerName 'localhost' -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 3
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[0].Exception.Message | Should-Be 'Access denied'
                $mockResult[1] | Should-BeFalse
                $mockResult[2] | Should-BeTrue
                Should-Invoke -CommandName Invoke-WebRequest -Exactly -Times 1 -Scope It
            }
        }

        Context 'When a URL reservation cannot be parsed' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('invalid')
                    }
                }

                Mock -CommandName Invoke-WebRequest
            }

            It 'Should report the invalid site and return false' {
                $mockResult = @(Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'localhost' -ErrorAction 'Continue' 2>&1)

                $mockResult.Count | Should-Be 2
                $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $mockResult[0].FullyQualifiedErrorId | Should-Be 'TSRSA0002,Test-SqlDscRSAccessible'
                $mockResult[1] | Should-BeFalse
                Should-NotInvoke -CommandName Invoke-WebRequest
            }
        }

        Context 'When URL reservations exist and sites are accessible' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService', 'ReportServerWebApp')
                        UrlString   = @('http://+:80', 'http://+:80')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return $true' {
                $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'localhost' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeTrue
            }
        }

        Context 'When using custom ServerName' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('http://+:80')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should use the specified server name in the URI' {
                $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'CustomServer' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeTrue

                Should-Invoke -CommandName Invoke-WebRequest -ParameterFilter {
                    $Uri -eq 'http://CustomServer/ReportServer'
                }
            }
        }

        Context 'When URL pattern includes non-standard port' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('http://+:8080')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should include port in the URI' {
                $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'localhost' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeTrue

                Should-Invoke -CommandName Invoke-WebRequest -ParameterFilter {
                    $Uri -eq 'http://localhost:8080/ReportServer'
                }
            }
        }

        Context 'When URL pattern uses HTTPS with standard port' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('https://+:443')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should not include port in the URI' {
                $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'localhost' -TimeoutSeconds 5 -RetryIntervalSeconds 1

                $result | Should-BeTrue

                Should-Invoke -CommandName Invoke-WebRequest -ParameterFilter {
                    $Uri -eq 'https://localhost/ReportServer'
                }
            }
        }

        Context 'When Detailed switch is specified with Configuration' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                    return @{
                        Application = @('ReportServerWebService', 'ReportServerWebApp')
                        UrlString   = @('http://+:80', 'http://+:80')
                    }
                }

                Mock -CommandName Invoke-WebRequest -MockWith {
                    return @{
                        StatusCode = 200
                    }
                }
            }

            It 'Should return a detailed object' {
                $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -ServerName 'localhost' -Detailed -TimeoutSeconds 5 -RetryIntervalSeconds 1

                Should-HaveType -Actual $result[0] -Expected ([System.Object])

                $result | Should-BeCollection -Count 2

                Should-HaveType -Actual $result[0] -Expected ([System.Management.Automation.PSCustomObject])
                Should-HaveType -Actual $result[1] -Expected ([System.Management.Automation.PSCustomObject])

                $reportServerResult = $result | Where-Object -FilterScript { $_.Site -eq 'ReportServerWebService' }
                $reportServerResult.Accessible | Should-BeTrue

                $reportsResult = $result | Where-Object -FilterScript { $_.Site -eq 'ReportServerWebApp' }
                $reportsResult.Accessible | Should-BeTrue
            }
        }
    }

    Context 'When testing retry logic' {
        Context 'When site becomes accessible on second attempt' {
            BeforeAll {
                $script:invokeCount = 0

                Mock -CommandName Invoke-WebRequest -MockWith {
                    $script:invokeCount++

                    if ($script:invokeCount -eq 1)
                    {
                        $mockException = [System.Net.WebException]::new('Connection refused')
                        $mockException | Add-Member -NotePropertyName 'Response' -NotePropertyValue $null -Force

                        throw $mockException
                    }

                    return @{
                        StatusCode = 200
                    }
                }
            }

            AfterAll {
                Remove-Variable -Name 'invokeCount' -Scope 'Script'
            }

            It 'Should return $true after retry succeeds' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -TimeoutSeconds 10 -RetryIntervalSeconds 1

                $result | Should-BeTrue
                $script:invokeCount | Should-Be 2
            }
        }

        Context 'When site returns 503 initially but becomes accessible on retry' {
            BeforeAll {
                $script:invokeCount = 0

                Mock -CommandName Invoke-WebRequest -MockWith {
                    $script:invokeCount++

                    if ($script:invokeCount -lt 3)
                    {
                        $mockException = [System.Net.WebException]::new('The remote server returned an error: (503) Service Unavailable.')
                        $mockResponse = [PSCustomObject] @{
                            StatusCode = 503
                        }
                        $mockException | Add-Member -NotePropertyName 'Response' -NotePropertyValue $mockResponse -Force

                        throw $mockException
                    }

                    return @{
                        StatusCode = 200
                    }
                }
            }

            AfterAll {
                Remove-Variable -Name 'invokeCount' -Scope 'Script'
            }

            It 'Should return $true after 503 is retried and succeeds' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -TimeoutSeconds 10 -RetryIntervalSeconds 1

                $result | Should-BeTrue
                $script:invokeCount | Should-Be 3
            }
        }

        Context 'When site never becomes accessible' {
            BeforeAll {
                $mockException = [System.Net.WebException]::new('Connection refused')
                $mockException | Add-Member -NotePropertyName 'Response' -NotePropertyValue $null -Force

                Mock -CommandName Invoke-WebRequest -MockWith {
                    throw $mockException
                }
            }

            It 'Should return $false after all retries exhausted' {
                $result = Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -TimeoutSeconds 3 -RetryIntervalSeconds 1

                $result | Should-BeFalse
            }
        }
    }

    Context 'When testing default parameter values' {
        BeforeAll {
            Mock -CommandName Get-ComputerName -MockWith {
                return 'TESTSERVER'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return @{
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                }
            }

            Mock -CommandName Invoke-WebRequest -MockWith {
                return @{
                    StatusCode = 200
                }
            }

            $mockCimInstance = [PSCustomObject] @{
                InstanceName                  = 'SSRS'
                VirtualDirectoryReportServer  = 'ReportServer'
                VirtualDirectoryReportManager = 'Reports'
            }
        }

        It 'Should use Get-ComputerName as default ServerName when not specified' {
            $result = Test-SqlDscRSAccessible -Configuration $mockCimInstance -TimeoutSeconds 5 -RetryIntervalSeconds 1

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-ComputerName -Exactly -Times 1
            Should-Invoke -CommandName Invoke-WebRequest -ParameterFilter {
                $Uri -eq 'http://TESTSERVER/ReportServer'
            }
        }
    }
}
