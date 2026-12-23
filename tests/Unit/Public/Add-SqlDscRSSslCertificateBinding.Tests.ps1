[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Add-SqlDscRSSslCertificateBinding' {
    Context 'When the operating system language lookup fails for the first configuration' {
        BeforeAll {
            . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

            $commandParameters = @{
                Application     = 'ReportServerWebService'
                CertificateHash = 'AABBCCDD'
                PassThru        = $true
                Force           = $true
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }
        }

        It 'Should report the language error and process the next configuration by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockConfigurations | Add-SqlDscRSSslCertificateBinding @commandParameters
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception | Should-BeSame $mockFailure
            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockConfigurations[1]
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
                    Add-SqlDscRSSslCertificateBinding @commandParameters -ErrorAction 'Stop' -OutVariable guardedOutput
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

    BeforeAll {
        Mock -CommandName Get-OperatingSystem -MockWith {
            return [PSCustomObject] @{
                OSLanguage = 1033
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [-Application] <string> [-CertificateHash] <string> [[-IPAddress] <string>] [[-Port] <int>] [[-Lcid] <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Add-SqlDscRSSslCertificateBinding').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When adding SSL certificate binding successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should add SSL certificate binding without errors' {
            $null = & ({ $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'CreateSSLCertificateBinding' -and
                $Arguments.CertificateHash -eq 'AABBCCDD' -and
                $Arguments.Application -eq 'ReportServerWebService' -and
                $Arguments.IPAddress -eq '0.0.0.0' -and
                $Arguments.Port -eq 443 -and
                $Arguments.Lcid -eq 1033
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When adding SSL certificate binding with custom parameters' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should use custom IP address and port' {
            $null = & ({ $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -IPAddress '192.168.1.1' -Port 8443 -Lcid 1031 -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $Arguments.IPAddress -eq '192.168.1.1' -and
                $Arguments.Port -eq 8443 -and
                $Arguments.Lcid -eq 1031
            }
            Should-NotInvoke -CommandName Get-OperatingSystem
        }
    }

    Context 'When adding SSL certificate binding with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When adding SSL certificate binding with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should add SSL certificate binding without confirmation' {
            $null = & ({ $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -Force })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method CreateSSLCertificateBinding() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -Confirm:$false } | Should-Throw -FullyQualifiedErrorId 'ASRSSCB0001,Add-SqlDscRSSslCertificateBinding'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should add SSL certificate binding' {
            $null = & ({ Add-SqlDscRSSslCertificateBinding -Configuration $mockCimInstance -CertificateHash 'AABBCCDD' -Application 'ReportServerWebService' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When using different application types' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should accept ReportServerWebApp application' {
            $null = & ({ $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportServerWebApp' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportServerWebApp'
            } -Times 1
        }

        It 'Should accept ReportManager application' {
            $null = & ({ $mockCimInstance | Add-SqlDscRSSslCertificateBinding -CertificateHash 'AABBCCDD' -Application 'ReportManager' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportManager'
            } -Times 1
        }
    }
}
