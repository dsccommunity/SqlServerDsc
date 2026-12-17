[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

<#
    .NOTES
        These tests validate removing the unattended execution account.
        Since the unattended execution account may not be configured,
        the tests may succeed or fail depending on the current state.
#>
Describe 'Remove-SqlDscRSUnattendedExecutionAccount' -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType @('SqlServer', 'ReportingServices'))) {
    Context 'When removing unattended execution account for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when removing unattended execution account' {
            $script:configuration | Remove-SqlDscRSUnattendedExecutionAccount -Force -ErrorAction 'Stop'
        }
    }

    Context 'When removing unattended execution account for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when removing unattended execution account' {
            $script:configuration | Remove-SqlDscRSUnattendedExecutionAccount -Force -ErrorAction 'Stop'
        }
    }

    Context 'When removing unattended execution account for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when removing unattended execution account' {
            $script:configuration | Remove-SqlDscRSUnattendedExecutionAccount -Force -ErrorAction 'Stop'
        }
    }

    Context 'When removing unattended execution account for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when removing unattended execution account' {
            $script:configuration | Remove-SqlDscRSUnattendedExecutionAccount -Force -ErrorAction 'Stop'
        }
    }
}
