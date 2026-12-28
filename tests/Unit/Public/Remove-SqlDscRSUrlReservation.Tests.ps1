[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscRSUrlReservation' {
    Context 'When the operating system language lookup fails for the second configuration' {
        BeforeAll {
            $mockFailure = [System.UnauthorizedAccessException]::new('Cannot read Win32_OperatingSystem.')
            $mockConfigurations = @(
                [PSCustomObject] @{ InstanceName = 'FirstInstance' }
                [PSCustomObject] @{ InstanceName = 'FailedInstance' }
                [PSCustomObject] @{ InstanceName = 'NextInstance' }
            )

            $mockCommandParameters = @{
                Application = 'ReportServerWebService'
                UrlString   = 'http://+:80'
                PassThru    = $true
                Force       = $true
            }

            Mock -CommandName Invoke-RsCimMethod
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
            $mockResult = @($mockConfigurations | Remove-SqlDscRSUrlReservation @mockCommandParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockConfigurations[0]
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception | Should-BeSame $mockFailure
            $mockResult[2] | Should-BeSame $mockConfigurations[2]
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
                $mockConfigurations | Remove-SqlDscRSUrlReservation @mockCommandParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception | Should-BeSame $mockFailure
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockConfigurations[0]
            Should-Invoke -CommandName Get-OperatingSystem -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'FirstInstance' -and $Arguments.Lcid -eq 1053
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'NextInstance' }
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
            (Get-Command -Name 'Remove-SqlDscRSUrlReservation').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Remove-SqlDscRSUrlReservation'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-Application] <string> [-UrlString] <string> [[-Lcid] <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Remove-SqlDscRSUrlReservation'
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscRSUrlReservation').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Remove-SqlDscRSUrlReservation'
                MockParameterName  = 'Application'
                MockExpectedValues = @('ReportServerWebService', 'ReportServerWebApp', 'ReportManager')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Remove-SqlDscRSUrlReservation').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
        }
    }

    Context 'When removing URL reservation successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should remove URL reservation without errors' {
            $null = & ({ $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'RemoveURL' -and
                $Arguments.Application -eq 'ReportServerWebService' -and
                $Arguments.UrlString -eq 'http://+:80' -and
                $Arguments.Lcid -eq 1033
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When removing URL reservation with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When removing URL reservation with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should remove URL reservation without confirmation' {
            $null = & ({ $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When removing URL reservation with custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should use the specified Lcid' {
            $null = & ({ $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Lcid 1031 -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Lcid -eq 1031
            } -Times 1
        }

        It 'Should not call Get-OperatingSystem when Lcid is specified' {
            $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Lcid 1031 -Confirm:$false

            Should-NotInvoke -CommandName Get-OperatingSystem
        }
    }

    Context 'When CIM method fails with ExtendedErrors' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method RemoveURL() failed with an error. Error: Access denied;Permission error (HRESULT:-2147024891)'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'RSRUR0001,Remove-SqlDscRSUrlReservation'
        }
    }

    Context 'When CIM method fails with Error property' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method RemoveURL() failed with an error. Error: Access denied (HRESULT:-2147024891)'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'RSRUR0001,Remove-SqlDscRSUrlReservation'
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
            $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -WhatIf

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

        It 'Should remove URL reservation' {
            $null = & ({ Remove-SqlDscRSUrlReservation -Configuration $mockCimInstance -Application 'ReportServerWebService' -UrlString 'http://+:80' -Confirm:$false })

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
            $null = & ({ $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebApp' -UrlString 'http://+:80' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportServerWebApp'
            } -Times 1
        }

        It 'Should accept ReportManager application' {
            $null = & ({ $mockCimInstance | Remove-SqlDscRSUrlReservation -Application 'ReportManager' -UrlString 'http://+:80' -Confirm:$false })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.Application -eq 'ReportManager'
            } -Times 1
        }
    }
}
