[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Enable-SqlDscRsSecureConnection' {
    Context 'When enabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should enable secure connection using pipeline' {
            # Enable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Enable-SqlDscRsSecureConnection -Force

            # Verify secure connection is enabled (level 1 or higher means enabled)
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-BeGreaterThanOrEqual 1
        }
    }

    Context 'When enabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should enable secure connection using pipeline' {
            # Enable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Enable-SqlDscRsSecureConnection -Force

            # Verify secure connection is enabled (level 1 or higher means enabled)
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-BeGreaterThanOrEqual 1
        }
    }

    Context 'When enabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should enable secure connection using pipeline' {
            # Enable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Enable-SqlDscRsSecureConnection -Force

            # Verify secure connection is enabled (level 1 or higher means enabled)
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-BeGreaterThanOrEqual 1
        }
    }

    Context 'When enabling secure connection for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should enable secure connection for PBIRS using pipeline' {
            # Enable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $config | Enable-SqlDscRsSecureConnection -Force

            # Verify secure connection is enabled (level 1 or higher means enabled)
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.SecureConnectionLevel | Should-BeGreaterThanOrEqual 1
        }
    }
}
