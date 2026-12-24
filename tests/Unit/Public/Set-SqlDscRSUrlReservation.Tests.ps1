[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSUrlReservation' -Tag 'Public' {
    BeforeDiscovery {
        $reservationModes = @(
            @{
                Mode           = 'Set'
                ExpectedUrl    = 'http://+:80'
                ModeParameters = @{
                    Application = 'ReportServerWebService'
                    UrlString   = 'http://+:80'
                }
            }
            @{
                Mode           = 'Recreate'
                ExpectedUrl    = 'https://+:443'
                ModeParameters = @{ RecreateExisting = $true }
            }
        )

        $reservationFailures = @(
            @{
                FailedMethod = 'ListReservedUrls'
                ErrorId      = 'GSRUR0001'
                Calls        = 'SSRS ListReservedUrls'
            }
            @{
                FailedMethod = 'RemoveURL'
                ErrorId      = 'RSRUR0001'
                Calls        = 'SSRS ListReservedUrls, SSRS RemoveURL'
            }
            @{
                FailedMethod = 'ReserveUrl'
                ErrorId      = 'ASRUR0001'
                Calls        = 'SSRS ListReservedUrls, SSRS RemoveURL, SSRS ReserveUrl'
            }
        )
    }

    Context 'When <FailedMethod> fails on the first configuration' -ForEach $reservationFailures {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $mockSecondConfiguration = [PSCustomObject] @{ InstanceName = 'PBIRS' }
            $mockCalls = [System.Collections.Generic.List[System.String]]::new()
            $mockFailure = [System.InvalidOperationException]::new('The CIM method failed.')
            $reservationParameters = @{
                Lcid     = 1033
                Force    = $true
                PassThru = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                $mockCalls.Add("$($CimInstance.InstanceName) $MethodName")

                if ($CimInstance.InstanceName -eq 'SSRS' -and $MethodName -eq $FailedMethod)
                {
                    throw $mockFailure
                }

                if ($MethodName -eq 'ListReservedUrls')
                {
                    return [PSCustomObject] @{
                        Application = @('ReportServerWebService')
                        UrlString   = @('https://+:443')
                    }
                }
            }
        }

        BeforeEach {
            $mockCalls.Clear()
        }

        It 'Should report the error and return no configuration in <Mode> mode' -ForEach $reservationModes {
            $records = @(Set-SqlDscRSUrlReservation @reservationParameters @ModeParameters -Configuration $mockConfiguration -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 0
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSUrlReservation"
            $commandErrors[0].TargetObject | Should-BeSame $mockConfiguration
            $commandErrors[0].Exception.GetType() | Should-Be ([System.Exception])
            $commandErrors[0].Exception.InnerException | Should-BeSame $mockFailure
            ($mockCalls -join ', ') | Should-Be $Calls
        }

        It 'Should let the caller catch the error in <Mode> mode with ErrorAction Stop' -ForEach $reservationModes {
            $caughtError = $null
            $configurationOutput = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                $mockConfiguration, $mockSecondConfiguration |
                    Set-SqlDscRSUrlReservation @reservationParameters @ModeParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $configurationOutput.Add($_) }
            }
            catch [System.Exception]
            {
                $caughtError = $_
            }

            $configurationOutput.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSUrlReservation"
            $caughtError.Exception.InnerException | Should-BeSame $mockFailure
            ($mockCalls -join ', ') | Should-Be $Calls
        }

        It 'Should replace the reservation on the second configuration in <Mode> mode' -ForEach $reservationModes {
            $records = @($mockConfiguration, $mockSecondConfiguration | Set-SqlDscRSUrlReservation @reservationParameters @ModeParameters -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockSecondConfiguration
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSUrlReservation"
            ($mockCalls -join ', ') | Should-Be "$Calls, PBIRS ListReservedUrls, PBIRS RemoveURL, PBIRS ReserveUrl"
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'PBIRS' -and $MethodName -eq 'ReserveUrl' -and
                    $Arguments.Application -eq 'ReportServerWebService' -and $Arguments.UrlString -eq $ExpectedUrl -and
                    $Arguments.Lcid -eq 1033
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscRSUrlReservation').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscRSUrlReservation'
                MockParameterSetName   = 'Set'
                MockExpectedParameters = '-Configuration <Object> -Application <string> -UrlString <string[]> [-Lcid <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscRSUrlReservation'
                MockParameterSetName   = 'Recreate'
                MockExpectedParameters = '-Configuration <Object> -RecreateExisting [-Lcid <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use Set as the default parameter set' {
            (Get-Command -Name 'Set-SqlDscRSUrlReservation').DefaultParameterSet | Should-Be 'Set'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Set-SqlDscRSUrlReservation'
                MockParameterSetName           = 'Set'
                MockExpectedPipelineParameters = @('Configuration')
            }
            @{
                MockCommandName                = 'Set-SqlDscRSUrlReservation'
                MockParameterSetName           = 'Recreate'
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
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscRSUrlReservation').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-SqlDscRSUrlReservation'
                MockParameterName  = 'Application'
                MockExpectedValues = @('ReportServerWebService', 'ReportServerWebApp', 'ReportManager')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscRSUrlReservation').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
        }
    }

    Context 'When setting URL reservations with no changes needed' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'https://+:443')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should return the configuration without writes' {
            $result = $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force -PassThru

            $result | Should-BeSame $mockCimInstance
            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Add-SqlDscRSUrlReservation
            Should-NotInvoke -CommandName Remove-SqlDscRSUrlReservation
        }
    }

    Context 'When adding new URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add the new URL' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When removing existing URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'https://+:443')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should remove the URL not in the desired list' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When both adding and removing URL reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService')
                    UrlString   = @('http://+:80', 'http://+:8080')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add new and remove old URLs' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'https://+:443'
            } -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $UrlString -eq 'http://+:8080'
            } -Times 1
        }
    }

    Context 'When using PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force -PassThru

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should pass Lcid to Add-SqlDscRSUrlReservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -Lcid 1031 -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Lcid -eq 1031
            } -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation
            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80' -WhatIf

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should set URL reservations' {
            $null = & ({ Set-SqlDscRSUrlReservation -Configuration $mockCimInstance -Application 'ReportServerWebService' -UrlString 'http://+:80' -Force })

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
        }
    }

    Context 'When no current reservations exist for application' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebApp')
                    UrlString   = @('http://+:80')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should add all specified URLs' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString 'http://+:80', 'https://+:443' -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 2
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    BeforeDiscovery {
        $emptyListingCases = @(
            @{
                ListingShape = 'null properties'
                ListingValue = $null
            }
            @{
                ListingShape = 'empty arrays'
                ListingValue = @()
            }
        )
    }

    Context 'When the successful CIM listing contains <ListingShape>' -ForEach $emptyListingCases {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $commandParameters = @{
                Configuration = $mockConfiguration
                Lcid          = 1033
                Force         = $true
                PassThru      = $true
                Application   = 'ReportServerWebService'
                UrlString     = 'http://+:80'
            }

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Invoke-RsCimMethod -ParameterFilter { $MethodName -eq 'ListReservedUrls' } -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = $ListingValue
                    UrlString   = $ListingValue
                }
            }
        }

        It 'Should add the requested URL and return the configuration' {
            $result = Set-SqlDscRSUrlReservation @commandParameters

            $result | Should-BeSame $mockConfiguration
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'ListReservedUrls'
            }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'ReserveUrl'
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $MethodName -eq 'RemoveURL' }
        }
    }

    Context 'When using RecreateExisting with multiple applications' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebService', 'ReportServerWebApp', 'ReportServerWebApp')
                    UrlString   = @('http://+:80', 'https://+:443', 'http://+:80', 'https://+:443')
                    Account     = @('NT SERVICE\SSRS', 'NT SERVICE\SSRS', 'NT SERVICE\SSRS', 'NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should remove and re-add all existing URL reservations' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Scope It -Times 4
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Scope It -Times 4
        }

        It 'Should remove each URL reservation before re-adding' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1
        }

        It 'Should re-add each URL reservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebService' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'http://+:80'
            } -Scope It -Times 1

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Application -eq 'ReportServerWebApp' -and $UrlString -eq 'https://+:443'
            } -Scope It -Times 1
        }
    }

    Context 'When using RecreateExisting with custom Lcid' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                    Account     = @('NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should pass Lcid to Add-SqlDscRSUrlReservation' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Lcid 1031 -Force

            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -ParameterFilter {
                $Lcid -eq 1031
            } -Times 1
        }
    }

    Context 'When using RecreateExisting with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                    Account     = @('NT SERVICE\SSRS')
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force -PassThru

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using RecreateExisting with no existing reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @()
                    UrlString   = @()
                    Account     = @()
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When using RecreateExisting with WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation
            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -WhatIf

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }

    Context 'When using RecreateExisting with null reservations' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSUrlReservation -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = $null
                    UrlString   = $null
                    Account     = $null
                }
            }

            Mock -CommandName Add-SqlDscRSUrlReservation
            Mock -CommandName Remove-SqlDscRSUrlReservation
        }

        It 'Should not call any modification commands' {
            $mockCimInstance | Set-SqlDscRSUrlReservation -RecreateExisting -Force

            Should-Invoke -CommandName Get-SqlDscRSUrlReservation -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSUrlReservation -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSUrlReservation -Exactly -Times 0
        }
    }
}
