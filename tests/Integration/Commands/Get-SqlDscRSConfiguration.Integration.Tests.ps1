[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSConfiguration' {
    Context 'When getting the configuration CIM instance for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should return the configuration CIM instance for SSRS instance' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
            @(0, 1, 2) | Should-ContainCollection ($result.SecureConnectionLevel)
            $result | Should-HaveType 'Microsoft.Management.Infrastructure.CimInstance'
        }
    }

    Context 'When getting the configuration CIM instance for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should return the configuration CIM instance for SSRS instance' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
            @(0, 1, 2) | Should-ContainCollection ($result.SecureConnectionLevel)
            $result | Should-HaveType 'Microsoft.Management.Infrastructure.CimInstance'
        }
    }

    Context 'When getting the configuration CIM instance for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should return the configuration CIM instance for SSRS instance' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
            @(0, 1, 2) | Should-ContainCollection ($result.SecureConnectionLevel)
            $result | Should-HaveType 'Microsoft.Management.Infrastructure.CimInstance'
        }
    }

    Context 'When getting the configuration CIM instance for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should return the configuration CIM instance for PBIRS instance' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'PBIRS'
            @(0, 1, 2) | Should-ContainCollection ($result.SecureConnectionLevel)
            $result | Should-HaveType 'Microsoft.Management.Infrastructure.CimInstance'
        }
    }

    Context 'When getting configuration with explicit version' -Tag @('Integration_SQL2019_RS') {
        It 'Should return the configuration CIM instance when version is specified' {
            $version = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'CurrentVersion' -ErrorAction 'Stop' |
                Get-SqlDscRSVersion -ErrorAction 'Stop'

            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -Version $version.Major -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }
}
