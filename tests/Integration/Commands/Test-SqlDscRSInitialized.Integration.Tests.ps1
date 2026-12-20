[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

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
