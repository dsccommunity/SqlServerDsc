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

    Context 'When <Scenario> for the first configuration' -ForEach $serviceFailures {
        BeforeAll {
            $mockConfigurations = @(
                [PSCustomObject] @{ InstanceName = 'FailedInstance'; ServiceName = 'FailedService' }
                [PSCustomObject] @{ InstanceName = 'NextInstance'; ServiceName = 'RunningService' }
            )
            $commandParameters = @{ DatabaseName = 'ReportServer' }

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

        It 'Should report the service error and process the next configuration by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockConfigurations | Request-SqlDscRSDatabaseScript @commandParameters
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-Be 'CREATE DATABASE [NextInstance]'
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should let the caller catch the service error with ErrorAction Stop' {
            $caughtError = $null
            $guardedOutput = @()
            $continued = $false

            try
            {
                $null = $mockConfigurations |
                    Request-SqlDscRSDatabaseScript @commandParameters -ErrorAction 'Stop' -OutVariable guardedOutput
                $continued = $true
            }
            catch
            {
                $caughtError = $_
            }

            ($caughtError.FullyQualifiedErrorId -split ',')[0] | Should-Be $ErrorId
            $guardedOutput.Count | Should-Be 0
            $continued | Should-BeFalse
            Should-NotInvoke -CommandName Get-OperatingSystem
            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    Context 'When the operating system language lookup fails for the first configuration' {
        BeforeAll {
            . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

            $commandParameters = @{
                DatabaseName = 'ReportServer'
            }

            Mock -CommandName Get-Service -MockWith { return [PSCustomObject] @{ Status = 'Running' } }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{ Script = "CREATE DATABASE [$($CimInstance.InstanceName)]" }
            }
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }
        }

        It 'Should report the language error and process the next configuration by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockConfigurations | Request-SqlDscRSDatabaseScript @commandParameters
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception | Should-BeSame $mockFailure
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-Be 'CREATE DATABASE [NextInstance]'
            $result.Continued | Should-BeTrue
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should let a typed catch handle the language error with ErrorAction Stop' {
            $caughtError = $null
            $guardedOutput = @()
            $continued = $false

            try
            {
                $null = $mockConfigurations |
                    Request-SqlDscRSDatabaseScript @commandParameters -ErrorAction 'Stop' -OutVariable guardedOutput
                $continued = $true
            }
            catch [System.UnauthorizedAccessException]
            {
                $caughtError = $_
            }

            $caughtError.Exception | Should-BeSame $mockFailure
            $guardedOutput.Count | Should-Be 0
            $continued | Should-BeFalse
            Should-NotInvoke -CommandName Invoke-RsCimMethod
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
            $null = { $mockCimInstance | Request-SqlDscRSDatabaseScript -DatabaseName 'ReportServer' } | Should-Throw -FullyQualifiedErrorId 'RSRDBS0001,Request-SqlDscRSDatabaseScript'
        }
    }
}
