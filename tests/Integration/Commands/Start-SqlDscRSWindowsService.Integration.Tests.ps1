[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Start-SqlDscRSWindowsService' {
    Context 'When starting Windows service for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should start Windows service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when Windows service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting Windows service for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should start Windows service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when Windows service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting Windows service for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should start Windows service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when Windows service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting Windows service for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should start Windows service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when Windows service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $config | Start-SqlDscRSWindowsService -Force -ErrorAction 'Stop'

            # Verify Windows service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.IsWindowsServiceEnabled | Should-BeTrue
        }
    }
}
