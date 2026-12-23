[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSVirtualDirectory' {
    Context 'When the operating system language lookup fails for the first configuration' {
        BeforeAll {
            . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

            $commandParameters = @{
                Application      = 'ReportServerWebService'
                VirtualDirectory = 'ReportServer'
                PassThru         = $true
                Force            = $true
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }
        }

        It 'Should report the language error and process the next configuration by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockConfigurations | Set-SqlDscRSVirtualDirectory @commandParameters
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
                    Set-SqlDscRSVirtualDirectory @commandParameters -ErrorAction 'Stop' -OutVariable guardedOutput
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
                ExpectedParameters = '[-Configuration] <Object> [-Application] <string> [-VirtualDirectory] <string> [[-Lcid] <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscRSVirtualDirectory').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When setting virtual directory successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set virtual directory without errors' {
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetVirtualDirectory' -and
                $Arguments.Application -eq 'ReportServerWebService' -and
                $Arguments.VirtualDirectory -eq 'ReportServer' -and
                $Arguments.Lcid -eq 1033
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting virtual directory with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When setting virtual directory with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set virtual directory without confirmation' {
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Force })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When setting virtual directory with custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should use the specified Lcid' {
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Lcid 1031 -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Lcid -eq 1031
            } -Times 1
        }

        It 'Should not call Get-OperatingSystem when Lcid is specified' {
            $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Lcid 1031 -Confirm:$false

            Should-NotInvoke -CommandName Get-OperatingSystem
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetVirtualDirectory() failed with an error. Error: Access denied (HRESULT:-2147024891)'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Confirm:$false } | Should-Throw -FullyQualifiedErrorId 'SSRSVD0001,Set-SqlDscRSVirtualDirectory'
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
            $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -WhatIf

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

        It 'Should set virtual directory' {
            $null = & ({ Set-SqlDscRSVirtualDirectory -Configuration $mockCimInstance -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Confirm:$false })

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
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebApp' -VirtualDirectory 'Reports' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportServerWebApp'
            } -Times 1
        }

        It 'Should accept ReportManager application' {
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportManager' -VirtualDirectory 'Reports' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportManager'
            } -Times 1
        }
    }

    Context 'When using different virtual directory names' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should accept custom virtual directory name' {
            $null = & ({ $mockCimInstance | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer_Custom' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.VirtualDirectory -eq 'ReportServer_Custom'
            } -Times 1
        }
    }
}
