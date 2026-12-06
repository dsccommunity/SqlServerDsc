[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Request-SqlDscRSDatabaseUpgradeScript' {
    Context 'When requesting database upgrade script for SQL Server 2017 Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should return database upgrade script or empty result' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result = $configuration | Request-SqlDscRSDatabaseUpgradeScript -ErrorAction 'Stop'

            $result | Should-HaveType ([System.String])
        }
    }

    Context 'When requesting database upgrade script for SQL Server 2019 Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should return database upgrade script or empty result' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result = $configuration | Request-SqlDscRSDatabaseUpgradeScript -ErrorAction 'Stop'

            $result | Should-HaveType ([System.String])
        }
    }

    Context 'When requesting database upgrade script for SQL Server 2022 Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should return database upgrade script or empty result' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result = $configuration | Request-SqlDscRSDatabaseUpgradeScript -ErrorAction 'Stop'

            $result | Should-HaveType ([System.String])
        }
    }

    Context 'When requesting database upgrade script for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should return database upgrade script or empty result' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $result = $configuration | Request-SqlDscRSDatabaseUpgradeScript -ErrorAction 'Stop'

            $result | Should-HaveType ([System.String])
        }
    }
}
