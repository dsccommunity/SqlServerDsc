[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSSslCertificateBinding' {
    Context 'When the operating system language lookup fails for the first configuration' {
        BeforeAll {
            . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Application     = @('ReportServerWebService')
                    CertificateHash = @('AABBCCDD')
                    IPAddress       = @('0.0.0.0')
                    Port            = @(443)
                }
            }
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }
        }

        It 'Should report the language error and process the next configuration' {
            $records = @($mockConfigurations | Get-SqlDscRSSslCertificateBinding -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception | Should-BeSame $mockFailure
            $result.Count | Should-Be 1
            $result[0].Lcid | Should-Be 1053
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should let a typed catch handle the language error with ErrorAction Stop' {
            $caughtError = $null
            $guardedOutput = @()

            try
            {
                $null = $mockConfigurations |
                    Get-SqlDscRSSslCertificateBinding -ErrorAction 'Stop' -OutVariable guardedOutput
            }
            catch [System.UnauthorizedAccessException]
            {
                $caughtError = $_
            }

            $caughtError.Exception | Should-BeSame $mockFailure
            $guardedOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    BeforeAll {
        Mock -CommandName Get-OperatingSystem -MockWith {
            return [PSCustomObject] @{
                OSLanguage = 1033
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSSslCertificateBinding').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSSslCertificateBinding'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [[-Lcid] <int>] [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscRSSslCertificateBinding'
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSSslCertificateBinding').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Management.Automation.PSCustomObject')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When getting SSL certificate bindings successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Application = @('ReportServerWebService', 'ReportServerWebApp')
                    CertificateHash = @('AABBCCDD', 'EEFFAABB')
                    IPAddress = @('0.0.0.0', '0.0.0.0')
                    Port = @(443, 443)
                    Lcid = @(1033, 1033)
                }
            }
        }

        It 'Should return SSL certificate bindings' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificateBinding

            $result | Should-BeCollection -Count 2
            $result[0].Application | Should-Be 'ReportServerWebService'
            $result[0].CertificateHash | Should-Be 'AABBCCDD'
            $result[1].Application | Should-Be 'ReportServerWebApp'
            $result[1].CertificateHash | Should-Be 'EEFFAABB'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListSSLCertificateBindings' -and
                $Arguments.Lcid -eq 1033
            } -Times 1
        }
    }

    Context 'When there are no SSL certificate bindings' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Application = @()
                    CertificateHash = @()
                    IPAddress = @()
                    Port = @()
                    Lcid = @()
                }
            }
        }

        It 'Should return an empty result' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificateBinding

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
                throw 'Method ListSSLCertificateBindings() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Get-SqlDscRSSslCertificateBinding } | Should-Throw -FullyQualifiedErrorId 'GSRSSCB0001,Get-SqlDscRSSslCertificateBinding'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Application = @('ReportServerWebService')
                    CertificateHash = @('AABBCCDD')
                    IPAddress = @('0.0.0.0')
                    Port = @(443)
                    Lcid = @(1033)
                }
            }
        }

        It 'Should get SSL certificate bindings' {
            $result = Get-SqlDscRSSslCertificateBinding -Configuration $mockCimInstance

            $result | Should-BeCollection -Count 1

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When specifying Lcid parameter explicitly' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    Application = @('ReportServerWebService')
                    CertificateHash = @('AABBCCDD')
                    IPAddress = @('0.0.0.0')
                    Port = @(443)
                    Lcid = @(1031)
                }
            }
        }

        It 'Should use the specified Lcid' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificateBinding -Lcid 1031

            $result.Lcid | Should-Be 1031

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $Arguments.Lcid -eq 1031
            }

            Should-NotInvoke -CommandName Get-OperatingSystem
        }
    }
}
