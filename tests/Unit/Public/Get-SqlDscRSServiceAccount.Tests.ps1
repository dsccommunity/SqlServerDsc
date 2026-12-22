[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSServiceAccount' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscRSServiceAccount').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When getting service account successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                WindowsServiceIdentityActual = 'NT SERVICE\SQLServerReportingServices'
            }
        }

        It 'Should return the service account name' {
            $result = $mockCimInstance | Get-SqlDscRSServiceAccount

            $result | Should-Be 'NT SERVICE\SQLServerReportingServices'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                WindowsServiceIdentityActual = 'DOMAIN\ServiceAccount'
            }
        }

        It 'Should return the service account name' {
            $result = Get-SqlDscRSServiceAccount -Configuration $mockCimInstance

            $result | Should-Be 'DOMAIN\ServiceAccount'
        }
    }
}
