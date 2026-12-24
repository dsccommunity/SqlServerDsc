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
    BeforeDiscovery {
        $serviceFailures = @(
            @{
                Scenario    = 'the lookup is denied'
                ErrorId     = 'ServiceAccessDenied'
                LookupFails = $true
                Service     = $null
            }
            @{
                Scenario    = 'the service is stopped'
                ErrorId     = 'RSRDBS0002'
                LookupFails = $false
                Service     = [PSCustomObject] @{ Status = 'Stopped' }
            }
            @{
                Scenario    = 'the service lookup returns no service'
                ErrorId     = 'RSRDBS0002'
                LookupFails = $false
                Service     = $null
            }
        )
    }

    Context 'When <Scenario> for the second configuration' -ForEach $serviceFailures {
        BeforeAll {
            $mockConfigurations = @(
                [PSCustomObject] @{ InstanceName = 'FirstInstance'; ServiceName = 'FirstService' }
                [PSCustomObject] @{ InstanceName = 'FailedInstance'; ServiceName = 'FailedService' }
                [PSCustomObject] @{ InstanceName = 'NextInstance'; ServiceName = 'RunningService' }
            )
            $mockCommandParameters = @{ DatabaseName = 'ReportServer' }

            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{ Status = 'Running' }
            }
            Mock -CommandName Get-Service -ParameterFilter { $Name -eq 'FailedService' } -MockWith {
                if ($LookupFails)
                {
                    $mockAccessError = [System.Management.Automation.ErrorRecord]::new(
                        [System.UnauthorizedAccessException]::new('Cannot read FailedService.'),
                        'ServiceAccessDenied',
                        [System.Management.Automation.ErrorCategory]::PermissionDenied,
                        $Name
                    )

                    throw $mockAccessError
                }

                return $Service
            }
            Mock -CommandName Get-OperatingSystem -MockWith { return [PSCustomObject] @{ OSLanguage = 1053 } }
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{ Script = "CREATE DATABASE [$($CimInstance.InstanceName)]" }
            }
        }

        It 'Should process only the first and third configurations with ErrorAction Continue' {
            $mockResult = @($mockConfigurations | Request-SqlDscRSDatabaseScript @mockCommandParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-Be 'CREATE DATABASE [FirstInstance]'
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            ($mockResult[1].FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
            $mockResult[2] | Should-Be 'CREATE DATABASE [NextInstance]'
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'FirstInstance' -and $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should stop before the third configuration with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockConfigurations | Request-SqlDscRSDatabaseScript @mockCommandParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            ($mockError.FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-Be 'CREATE DATABASE [FirstInstance]'
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'FirstInstance' -and $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'NextInstance' }
        }
    }

    Context 'When the operating system language lookup fails for the second configuration' {
        BeforeAll {
            $mockFailure = [System.UnauthorizedAccessException]::new('Cannot read Win32_OperatingSystem.')
            $mockConfigurations = @(
                [PSCustomObject] @{ InstanceName = 'FirstInstance'; ServiceName = 'ReportServer' }
                [PSCustomObject] @{ InstanceName = 'FailedInstance'; ServiceName = 'ReportServer' }
                [PSCustomObject] @{ InstanceName = 'NextInstance'; ServiceName = 'ReportServer' }
            )

            $mockCommandParameters = @{
                DatabaseName = 'ReportServer'
            }

            Mock -CommandName Get-Service -MockWith { return [PSCustomObject] @{ Status = 'Running' } }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{ Script = "CREATE DATABASE [$($CimInstance.InstanceName)]" }
            }
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }

            Mock -CommandName Get-OperatingSystem -MockWith {
                $mockLookupState.Count++

                if ($mockLookupState.Count -eq 2)
                {
                    throw $mockFailure
                }

                return [PSCustomObject] @{ OSLanguage = 1053 }
            }
        }

        It 'Should process only the first and third configurations with ErrorAction Continue' {
            $mockResult = @($mockConfigurations | Request-SqlDscRSDatabaseScript @mockCommandParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-Be 'CREATE DATABASE [FirstInstance]'
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception | Should-BeSame $mockFailure
            $mockResult[2] | Should-Be 'CREATE DATABASE [NextInstance]'
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 3 -Scope It
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'FirstInstance' -and $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should stop before the third configuration with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockConfigurations | Request-SqlDscRSDatabaseScript @mockCommandParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception | Should-BeSame $mockFailure
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-Be 'CREATE DATABASE [FirstInstance]'
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'FirstInstance' -and $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'NextInstance' }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Request-SqlDscRSDatabaseScript').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Request-SqlDscRSDatabaseScript'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-DatabaseName] <string> [[-Lcid] <int>] [<CommonParameters>]'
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
                MockCommandName                = 'Request-SqlDscRSDatabaseScript'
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
            $mockOutputTypes = @((Get-Command -Name 'Request-SqlDscRSDatabaseScript').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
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

            Mock -CommandName Get-OperatingSystem
            Mock -CommandName Get-Service -MockWith {
                return [PSCustomObject] @{
                    Name   = 'SQLServerReportingServices'
                    Status = 'Running'
                }
            }
        }

        It 'Should use the specified Lcid' {
            $null = $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' -Lcid 1053

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Get-OperatingSystem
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
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'RSRDBS0001,Request-SqlDscRSDatabaseScript'
        }
    }
}
