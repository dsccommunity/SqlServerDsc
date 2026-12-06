[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Restart-SqlDscRSService' {
    Context 'When restarting SQL Server 2017 Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should restart the service without error' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $configuration | Restart-SqlDscRSService -Force -ErrorAction 'Stop'
        }
    }

    Context 'When restarting SQL Server 2019 Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should restart the service without error' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $configuration | Restart-SqlDscRSService -Force -ErrorAction 'Stop'
        }
    }

    Context 'When restarting SQL Server 2022 Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should restart the service without error' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $configuration | Restart-SqlDscRSService -Force -ErrorAction 'Stop'
        }
    }

    Context 'When restarting Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should restart the service without error' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
            $configuration | Restart-SqlDscRSService -Force -ErrorAction 'Stop'
        }
    }
}
