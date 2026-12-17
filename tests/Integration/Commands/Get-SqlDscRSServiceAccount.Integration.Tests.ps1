[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

<#
    .NOTES
        These tests verify that the service account can be retrieved for Reporting
        Services instances. The tests run after Set-SqlDscRSServiceAccount has
        changed the service account to svc-RS, so we verify that account is set.
#>
Describe 'Get-SqlDscRSServiceAccount' -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType @('SqlServer', 'ReportingServices'))) {
    Context 'When getting service account for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $computerName = Get-ComputerName
            $script:expectedServiceAccount = '{0}\svc-RS' -f $computerName
        }

        It 'Should return the expected service account' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Get-SqlDscRSServiceAccount -ErrorAction 'Stop'

            $result | Should-BeString -CaseSensitive $script:expectedServiceAccount
        }
    }

    Context 'When getting service account for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $computerName = Get-ComputerName
            $script:expectedServiceAccount = '{0}\svc-RS' -f $computerName
        }

        It 'Should return the expected service account' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Get-SqlDscRSServiceAccount -ErrorAction 'Stop'

            $result | Should-BeString -CaseSensitive $script:expectedServiceAccount
        }
    }

    Context 'When getting service account for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $computerName = Get-ComputerName
            $script:expectedServiceAccount = '{0}\svc-RS' -f $computerName
        }

        It 'Should return the expected service account' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Get-SqlDscRSServiceAccount -ErrorAction 'Stop'

            $result | Should-BeString -CaseSensitive $script:expectedServiceAccount
        }
    }

    Context 'When getting service account for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $computerName = Get-ComputerName
            $script:expectedServiceAccount = '{0}\svc-RS' -f $computerName
        }

        It 'Should return the expected service account' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
            $result = $configuration | Get-SqlDscRSServiceAccount -ErrorAction 'Stop'

            $result | Should-BeString -CaseSensitive $script:expectedServiceAccount
        }
    }
}
