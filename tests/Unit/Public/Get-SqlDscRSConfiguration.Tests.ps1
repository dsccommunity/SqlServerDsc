[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSConfiguration' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            return @{
                InstanceName = $InstanceName
                InstanceId   = 'MSRS13.SSRS'
            }
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw [System.UnauthorizedAccessException]::new('Unexpected registry read')
        }

        $mockVersionPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.SSRS\MSSQLServer\CurrentVersion'

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            return '15.0.1103.41'
        } -ParameterFilter {
            $Path -eq $mockVersionPath -and $Name -eq 'CurrentVersion' -and $AllowMissing
        }
    }

    Context 'When the CurrentVersion registry read fails' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $Name -eq 'CurrentVersion'
            }

            Mock -CommandName Get-CimInstance
        }

        It 'Should preserve the read failure and skip Get-CimInstance' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Access denied'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-CimInstance
        }

        It 'Should pass the original exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'CurrentVersion'
            }
            Should-NotInvoke -CommandName Get-CimInstance
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSConfiguration').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSConfiguration'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-InstanceName] <string> [[-Version] <int>] [[-RetryCount] <int>] [[-RetryDelaySeconds] <int>] [-SkipRetry] [<CommonParameters>]'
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

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Get-SqlDscRSConfiguration'
                MockParameterName = 'RetryCount'
                MockMinimum       = 1
                MockMaximum       = 2147483646
            }
            @{
                MockCommandName   = 'Get-SqlDscRSConfiguration'
                MockParameterName = 'RetryDelaySeconds'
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSConfiguration').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    BeforeAll {
        InModuleScope -ScriptBlock {
            function script:Get-CimInstance
            {
                param
                (
                    [System.String]
                    $ClassName,

                    [System.String]
                    $Namespace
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
            Remove-Item -Path 'function:script:Get-CimInstance' -Force
        }
    }

    Context 'When getting configuration with explicit version' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] '15.0.1103.41'
            }

            $mockCimInstance = [PSCustomObject] @{
                InstanceName                 = 'SSRS'
                DatabaseServerName           = 'localhost'
                SecureConnectionLevel        = 0
                VirtualDirectoryReportServer = 'ReportServer'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return $mockCimInstance
            }
        }

        It 'Should return the configuration CIM instance' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -Version 15

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'

            Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                $ClassName -eq 'MSReportServer_ConfigurationSetting' -and
                $Namespace -eq 'root\Microsoft\SQLServer\ReportServer\RS_SSRS\v15\Admin'
            } -Times 1
        }

        It 'Should skip registry reads' {
            $null = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -Version 15

            Should-NotInvoke -CommandName Get-SqlDscRSVersion
        }
    }

    Context 'When getting configuration with auto-detected version' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] '15.0.1103.41'
            }

            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'SSRS'
                DatabaseServerName    = 'localhost'
                SecureConnectionLevel = 1
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return $mockCimInstance
            }
        }

        It 'Should auto-detect version and return configuration' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'

            Should-Invoke -CommandName Get-SqlDscRSVersion -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS'
            } -Times 1 -Scope It

            Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                $ClassName -eq 'MSReportServer_ConfigurationSetting' -and
                $Namespace -eq 'root\Microsoft\SQLServer\ReportServer\RS_SSRS\v15\Admin'
            } -Times 1
        }
    }

    Context 'When the registry has the version but the edition provider is unavailable' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return '16.0.1.0'
            } -ParameterFilter {
                $Name -eq 'CurrentVersion'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                throw 'Edition provider unavailable'
            } -ParameterFilter {
                $ClassName -eq 'MSReportServer_Instance'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return [PSCustomObject] @{
                    InstanceName = 'SSRS'
                    DatabaseName = 'ReportServer'
                }
            } -ParameterFilter {
                $ClassName -eq 'MSReportServer_ConfigurationSetting' -and
                $Namespace -eq 'root\Microsoft\SQLServer\ReportServer\RS_SSRS\v16\Admin'
            }
        }

        It 'Should return the configuration from the detected namespace without querying the edition' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -SkipRetry -ErrorAction 'Stop'

            $result.DatabaseName | Should-Be 'ReportServer'
            Should-NotInvoke -CommandName Get-CimInstance -ParameterFilter {
                $ClassName -eq 'MSReportServer_Instance'
            }
            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1 -Scope It -ParameterFilter {
                $ClassName -eq 'MSReportServer_ConfigurationSetting'
            }
        }
    }

    Context 'When instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'NonExistent' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCD0001,Get-SqlDscRSConfiguration'
        }
    }

    Context 'When version cannot be determined' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Name -eq 'CurrentVersion'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCD0002,Get-SqlDscRSConfiguration'
        }
    }

    Context 'When the registry returns an invalid CurrentVersion' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'unknown'
            } -ParameterFilter {
                $Name -eq 'CurrentVersion'
            }

            Mock -CommandName Get-CimInstance
        }

        It 'Should stop before querying the report server provider' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' -SkipRetry } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCD0002,Get-SqlDscRSConfiguration'

            Should-NotInvoke -CommandName Get-CimInstance
        }
    }

    Context 'When Get-CimInstance fails' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                throw 'CIM error'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCD0003,Get-SqlDscRSConfiguration'
        }
    }

    Context 'When configuration CIM instance is not found after filtering' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'OtherInstance'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return $mockCimInstance
            }

            Mock -CommandName Start-Sleep
        }

        It 'Should throw a terminating error after retrying' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCD0004,Get-SqlDscRSConfiguration'

            # Should retry once (default RetryCount = 1) plus initial attempt = 2 calls
            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 2
            Should-Invoke -CommandName Start-Sleep -Exactly -ParameterFilter {
                $Seconds -eq 30
            } -Times 1
        }

        It 'Should throw immediately with -SkipRetry' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' -SkipRetry } | Should-Throw -FullyQualifiedErrorId 'GSRSCD0004,Get-SqlDscRSConfiguration'

            # Should not retry
            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 1
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
        }
    }

    Context 'When configuration CIM instance is found on retry' {
        BeforeAll {
            $script:getCimInstanceCallCount = 0

            Mock -CommandName Get-CimInstance -MockWith {
                $script:getCimInstanceCallCount++

                if ($script:getCimInstanceCallCount -eq 1)
                {
                    # First call returns wrong instance
                    return [PSCustomObject] @{
                        InstanceName = 'OtherInstance'
                    }
                }

                # Second call returns correct instance
                return [PSCustomObject] @{
                    InstanceName          = 'SSRS'
                    DatabaseServerName    = 'localhost'
                    SecureConnectionLevel = 1
                }
            }

            Mock -CommandName Start-Sleep
        }

        AfterEach {
            $script:getCimInstanceCallCount = 0
        }

        It 'Should succeed on retry' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'

            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 2
            Should-Invoke -CommandName Start-Sleep -Exactly -ParameterFilter {
                $Seconds -eq 30
            } -Times 1
        }
    }

    Context 'When using custom retry parameters' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'OtherInstance'
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return $mockCimInstance
            }

            Mock -CommandName Start-Sleep
        }

        It 'Should retry the specified number of times with specified delay' {
            $null = { Get-SqlDscRSConfiguration -InstanceName 'SSRS' -RetryCount 3 -RetryDelaySeconds 10 } | Should-Throw -FullyQualifiedErrorId 'GSRSCD0004,Get-SqlDscRSConfiguration'

            # 1 initial + 3 retries = 4 calls
            Should-Invoke -CommandName Get-CimInstance -Exactly -Times 4
            Should-Invoke -CommandName Start-Sleep -Exactly -ParameterFilter {
                $Seconds -eq 10
            } -Times 3
        }
    }

    Context 'When getting PBIRS configuration' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName          = 'PBIRS'
                DatabaseServerName    = 'localhost\MSSQLSERVER'
                SecureConnectionLevel = 2
            }

            Mock -CommandName Get-CimInstance -MockWith {
                return $mockCimInstance
            }
        }

        It 'Should return PBIRS configuration' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -Version 15

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'PBIRS'

            Should-Invoke -CommandName Get-CimInstance -Exactly -ParameterFilter {
                $Namespace -eq 'root\Microsoft\SQLServer\ReportServer\RS_PBIRS\v15\Admin'
            } -Times 1
        }
    }
}
