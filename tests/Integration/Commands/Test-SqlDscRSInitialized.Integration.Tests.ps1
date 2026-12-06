[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Test-SqlDscRSInitialized' {
    Context 'When testing if SQL Server 2017 Reporting Services is initialized' -Tag @('Integration_SQL2017_RS') {
        It 'Should return initialization status' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Test-SqlDscRSInitialized -ErrorAction 'Stop'
            $result | Should-HaveType ([System.Boolean])
        }
    }

    Context 'When testing if SQL Server 2019 Reporting Services is initialized' -Tag @('Integration_SQL2019_RS') {
        It 'Should return initialization status' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Test-SqlDscRSInitialized -ErrorAction 'Stop'
            $result | Should-HaveType ([System.Boolean])
        }
    }

    Context 'When testing if SQL Server 2022 Reporting Services is initialized' -Tag @('Integration_SQL2022_RS') {
        It 'Should return initialization status' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $result = $configuration | Test-SqlDscRSInitialized -ErrorAction 'Stop'
            $result | Should-HaveType ([System.Boolean])
        }
    }

    Context 'When testing if Power BI Report Server is initialized' -Tag @('Integration_PowerBI') {
        It 'Should return initialization status' {
            $configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
            $result = $configuration | Test-SqlDscRSInitialized -ErrorAction 'Stop'
            $result | Should-HaveType ([System.Boolean])
        }
    }
}
