[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscRsSecureConnection' {
    Context 'When disabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should disable secure connection using pipeline' {
            # Disable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Disable-SqlDscRsSecureConnection -Force

            # Verify secure connection is disabled
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-Be 0
        }
    }

    Context 'When disabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should disable secure connection using pipeline' {
            # Disable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Disable-SqlDscRsSecureConnection -Force

            # Verify secure connection is disabled
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-Be 0
        }
    }

    Context 'When disabling secure connection for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should disable secure connection using pipeline' {
            # Disable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $config | Disable-SqlDscRsSecureConnection -Force

            # Verify secure connection is disabled
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.SecureConnectionLevel | Should-Be 0
        }
    }

    Context 'When disabling secure connection for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should disable secure connection for PBIRS using pipeline' {
            # Disable secure connection
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $config | Disable-SqlDscRsSecureConnection -Force

            # Verify secure connection is disabled
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.SecureConnectionLevel | Should-Be 0
        }
    }
}
