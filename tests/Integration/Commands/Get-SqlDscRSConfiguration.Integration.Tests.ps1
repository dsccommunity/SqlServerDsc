[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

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
            # Get version from setup configuration
            $setupConfig = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS'
            $version = ([System.Version] $setupConfig.CurrentVersion).Major

            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -Version $version

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }
}
