[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSUrlReservation' {
    BeforeAll {
        $mockCimInstance = [PSCustomObject] @{
            InstanceName = 'SSRS'
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscRSUrlReservation').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When getting URL reservations successfully' {
        BeforeAll {
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService', 'ReportServerWebApp')
                    UrlString   = @('http://+:80', 'http://+:80')
                }
            }
        }

        It 'Should return URL reservations without errors' {
            $result = $mockCimInstance | Get-SqlDscRSUrlReservation

            $result | Should-BeTruthy
            $result.Application | Should-BeCollection -Count 2
            $result.UrlString | Should-BeCollection -Count 2

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListReservedUrls'
            } -Times 1
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    HRESULT     = 0
                    Application = @('ReportServerWebService')
                    UrlString   = @('http://+:80')
                }
            }
        }

        It 'Should get URL reservations' {
            $result = Get-SqlDscRSUrlReservation -Configuration $mockCimInstance

            $result | Should-BeTruthy
            $result.Application | Should-ContainCollection 'ReportServerWebService'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When the CIM provider result cannot be obtained after retries' {
        BeforeAll {
            $mockProviderError = [System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new('Access denied;Permission error'),
                'IRCM0001',
                [System.Management.Automation.ErrorCategory]::InvalidResult,
                'ListReservedUrls'
            )
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw $mockProviderError
            }
        }

        It 'Should let the caller continue without a reservation by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Get-SqlDscRSUrlReservation -Configuration $mockCimInstance }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'GSRUR0001,Get-SqlDscRSUrlReservation'
            $result.Errors[0].Exception.InnerException.Message | Should-Be $mockProviderError.Exception.Message
            $result.Continued | Should-BeTrue
        }
    }

    Context 'When the CIM invocation throws an exception' {
        BeforeAll {
            $mockInvocationException = [System.InvalidOperationException]::new('Connection failed')
            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw $mockInvocationException
            }
        }

        It 'Should preserve the invocation exception for a guarded caller' {
            $reservationError = $null
            $reservationOutput = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                Get-SqlDscRSUrlReservation -Configuration $mockCimInstance -ErrorAction 'Stop' |
                    ForEach-Object -Process { $reservationOutput.Add($_) }
            }
            catch [System.InvalidOperationException]
            {
                $reservationError = $_
            }

            $reservationOutput.Count | Should-Be 0
            $reservationError.FullyQualifiedErrorId | Should-Be 'GSRUR0001,Get-SqlDscRSUrlReservation'
            $reservationError.Exception.InnerException | Should-HaveType ([System.InvalidOperationException])
            $reservationError.Exception.InnerException.Message | Should-Be $mockInvocationException.Message
        }
    }
}
