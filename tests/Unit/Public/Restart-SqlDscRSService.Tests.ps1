[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Create stub for Get-Service in module scope for cross-platform testing
    InModuleScope -ScriptBlock {
        # Inject a stub in the module scope to support testing cross-platform
        function script:Get-Service
        {
            [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('DscResource.AnalyzerRules\Measure-ParameterBlockParameterAttribute', '', Justification='The stub cannot use [Parameter()].')]
            param
            (
                $Name,
                $ErrorAction
            )

            throw 'Stub function Get-Service was called'
        }

        function script:Stop-Service
        {
            [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('DscResource.AnalyzerRules\Measure-ParameterBlockParameterAttribute', '', Justification='The stub cannot use [Parameter()].')]
            param
            (
                [Parameter(ValueFromPipeline = $true)]
                $InputObject,
                [Switch]
                $Force
            )

            throw 'Stub function Stop-Service was called'
        }

        function script:Start-Service
        {
            [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('DscResource.AnalyzerRules\Measure-ParameterBlockParameterAttribute', '', Justification='The stub cannot use [Parameter()].')]
            param
            (
                [Parameter(ValueFromPipeline = $true)]
                $InputObject
            )

            throw 'Stub function Start-Service was called'
        }
    }
}

Describe 'Restart-SqlDscRSService' {
    Context 'When the service is missing' {
        BeforeAll {
            Mock -CommandName Get-Service -MockWith {
                throw 'Lookup failed'
            }
            Mock -CommandName Stop-Service
        }

        It 'Should report the missing service without attempting a restart' {
            $null = { Restart-SqlDscRSService -ServiceName 'ReportServer' -ErrorAction 'Stop' -Confirm:$false } |
                Should-Throw -FullyQualifiedErrorId 'RSRSRS0001,Restart-SqlDscRSService'

            Should-NotInvoke -CommandName Stop-Service
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Restart-SqlDscRSService').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
            @{
                MockCommandName        = 'Restart-SqlDscRSService'
                MockParameterSetName   = 'ByServiceName'
                MockExpectedParameters = '-ServiceName <string> [-WaitTime <ushort>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Restart-SqlDscRSService'
                MockParameterSetName   = 'ByConfiguration'
                MockExpectedParameters = '-Configuration <Object> [-WaitTime <ushort>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
            @{
                MockCommandName        = 'Restart-SqlDscRSService'
                MockParameterSetName   = 'ByServiceName'
                MockExpectedParameters = '-ServiceName <string> [-WaitTime <uint16>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Restart-SqlDscRSService'
                MockParameterSetName   = 'ByConfiguration'
                MockExpectedParameters = '-Configuration <Object> [-WaitTime <uint16>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use ByServiceName as the default parameter set' {
            (Get-Command -Name 'Restart-SqlDscRSService').DefaultParameterSet | Should-Be 'ByServiceName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Restart-SqlDscRSService'
                MockParameterSetName           = 'ByServiceName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Restart-SqlDscRSService'
                MockParameterSetName           = 'ByConfiguration'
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
            $mockCmdletBinding = (Get-Command -Name 'Restart-SqlDscRSService').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Restart-SqlDscRSService').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
        }
    }

    Context 'When restarting service using ServiceName parameter' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @()
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
            Mock -CommandName Start-Sleep
        }

        It 'Should restart the service without errors' {
            $null = & ({ Restart-SqlDscRSService -ServiceName $mockServiceName -Confirm:$false })

            Should-Invoke -CommandName Get-Service -Exactly -ParameterFilter {
                $Name -eq $mockServiceName
            } -Times 1

            Should-Invoke -CommandName Stop-Service -Exactly -Times 1
            Should-Invoke -CommandName Start-Service -Exactly -Times 1
        }

        It 'Should not return anything by default' {
            $result = Restart-SqlDscRSService -ServiceName $mockServiceName -Confirm:$false

            $result | Should-BeFalsy
        }

        It 'Should not wait when WaitTime is 0' {
            Restart-SqlDscRSService -ServiceName $mockServiceName -WaitTime 0 -Confirm:$false

            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
        }

        It 'Should wait when WaitTime is specified' {
            Restart-SqlDscRSService -ServiceName $mockServiceName -WaitTime 30 -Confirm:$false

            Should-Invoke -CommandName Start-Sleep -Exactly -ParameterFilter {
                $Seconds -eq 30
            } -Times 1
        }
    }

    Context 'When restarting service using Configuration parameter' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = $mockServiceName
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @()
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should restart the service using the ServiceName from configuration' {
            $null = & ({ $mockCimInstance | Restart-SqlDscRSService -Confirm:$false })

            Should-Invoke -CommandName Get-Service -Exactly -ParameterFilter {
                $Name -eq $mockServiceName
            } -Times 1

            Should-Invoke -CommandName Stop-Service -Exactly -Times 1
            Should-Invoke -CommandName Start-Service -Exactly -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Restart-SqlDscRSService -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When using PassThru with Configuration parameter' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = $mockServiceName
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @()
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Restart-SqlDscRSService -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
            $result.ServiceName | Should-Be $mockServiceName
        }
    }

    Context 'When using Force' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @()
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should restart service without confirmation' {
            $null = & ({ Restart-SqlDscRSService -ServiceName $mockServiceName -Force })

            Should-Invoke -CommandName Stop-Service -Exactly -Times 1
            Should-Invoke -CommandName Start-Service -Exactly -Times 1
        }
    }

    Context 'When there are dependent services' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            $mockDependentService = [PSCustomObject] @{
                Name        = 'DependentService'
                DisplayName = 'Dependent Service'
                Status      = 'Running'
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @($mockDependentService)
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should restart the main service and dependent services' {
            $null = & ({ Restart-SqlDscRSService -ServiceName $mockServiceName -Confirm:$false })

            # Main service restart + dependent service restart
            Should-Invoke -CommandName Start-Service -Exactly -Times 2
        }
    }

    BeforeDiscovery {
        $restartFailures = @(
            @{
                FailedOperation = 'Stop-Service'
                ExpectedFailedOperations = 'Stop SQLServerReportingServices'
            }
            @{
                FailedOperation = 'Start-Service'
                ExpectedFailedOperations = 'Stop SQLServerReportingServices, Wait 30, Start SQLServerReportingServices'
            }
        )
    }

    Context 'When <FailedOperation> fails for the main service' -ForEach $restartFailures {
        BeforeAll {
            $mockFirstConfiguration = [PSCustomObject] @{ ServiceName = 'FirstService' }
            $mockFailedConfiguration = [PSCustomObject] @{ ServiceName = 'SQLServerReportingServices' }
            $mockHealthyConfiguration = [PSCustomObject] @{ ServiceName = 'PowerBIReportServer' }
            $mockConfigurations = @($mockFirstConfiguration, $mockFailedConfiguration, $mockHealthyConfiguration)
            $mockRestartException = [System.InvalidOperationException]::new('Service operation failed')
            $mockRestartParameters = @{
                Force    = $true
                PassThru = $true
                WaitTime = 30
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $Name
                    DisplayName       = $Name
                    Status            = 'Running'
                    DependentServices = @(
                        [PSCustomObject] @{
                            Name        = "$Name-RunningDependent"
                            DisplayName = 'Running dependent service'
                            Status      = 'Running'
                        }
                        [PSCustomObject] @{
                            Name        = "$Name-StoppedDependent"
                            DisplayName = 'Stopped dependent service'
                            Status      = 'Stopped'
                        }
                    )
                }
            }

            Mock -CommandName Stop-Service -MockWith {
                $mockOperations.Add("Stop $($InputObject.Name)")

                if ($FailedOperation -eq 'Stop-Service' -and $InputObject.Name -eq $mockFailedConfiguration.ServiceName)
                {
                    # The mock body must honor the service command's common parameter.
                    $errorAction = 'Continue'

                    if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                    {
                        $errorAction = $PesterBoundParameters.ErrorAction
                    }

                    Write-Error -Exception $mockRestartException -ErrorId 'ServiceCommandFailed' -ErrorAction $errorAction

                    return
                }

                $InputObject.DependentServices[0].Status = 'Stopped'
            }

            Mock -CommandName Start-Sleep -MockWith {
                $mockOperations.Add("Wait $Seconds")
            }

            Mock -CommandName Start-Service -MockWith {
                $mockOperations.Add("Start $($InputObject.Name)")

                if ($FailedOperation -eq 'Start-Service' -and $InputObject.Name -eq $mockFailedConfiguration.ServiceName)
                {
                    $errorAction = 'Continue'

                    if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                    {
                        $errorAction = $PesterBoundParameters.ErrorAction
                    }

                    Write-Error -Exception $mockRestartException -ErrorId 'ServiceCommandFailed' -ErrorAction $errorAction
                }
            }
        }

        BeforeEach {
            $mockOperations = [System.Collections.Generic.List[string]]::new()
        }

        It 'Should restart the first and third services with ErrorAction Continue' {
            $mockResult = @($mockConfigurations | Restart-SqlDscRSService @mockRestartParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstConfiguration
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception | Should-Be $mockRestartException
            $mockResult[1].FullyQualifiedErrorId | Should-MatchString '^ServiceCommandFailed(,|$)'
            $mockResult[2] | Should-BeSame $mockHealthyConfiguration
            $mockExpectedOperations = 'Stop FirstService, Wait 30, Start FirstService, Start FirstService-RunningDependent, ' +
                $ExpectedFailedOperations +
                ', Stop PowerBIReportServer, Wait 30, Start PowerBIReportServer, Start PowerBIReportServer-RunningDependent'
            $mockOperations -join ', ' | Should-Be $mockExpectedOperations
        }

        It 'Should skip the third service with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockConfigurations | Restart-SqlDscRSService @mockRestartParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.Exception | Should-Be $mockRestartException
            $mockError.FullyQualifiedErrorId | Should-MatchString '^ServiceCommandFailed(,|$)'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstConfiguration
            $mockExpectedOperations = 'Stop FirstService, Wait 30, Start FirstService, Start FirstService-RunningDependent, ' +
                $ExpectedFailedOperations
            $mockOperations -join ', ' | Should-Be $mockExpectedOperations
        }
    }

    Context 'When dependent service is not running' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            $mockDependentService = [PSCustomObject] @{
                Name        = 'DependentService'
                DisplayName = 'Dependent Service'
                Status      = 'Stopped'
            }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @($mockDependentService)
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should not restart stopped dependent services' {
            $null = & ({ Restart-SqlDscRSService -ServiceName $mockServiceName -Confirm:$false })

            # Only main service restart, not the stopped dependent service
            Should-Invoke -CommandName Start-Service -Exactly -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockServiceName = 'SQLServerReportingServices'

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name              = $mockServiceName
                    DisplayName       = 'SQL Server Reporting Services'
                    Status            = 'Running'
                    DependentServices = @()
                }
            }

            Mock -CommandName Stop-Service
            Mock -CommandName Start-Service
        }

        It 'Should not call Stop-Service or Start-Service' {
            Restart-SqlDscRSService -ServiceName $mockServiceName -WhatIf

            Should-Invoke -CommandName Stop-Service -Exactly -Times 0
            Should-Invoke -CommandName Start-Service -Exactly -Times 0
        }
    }
}
