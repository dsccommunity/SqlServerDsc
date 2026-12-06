[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Start-SqlDscRSWebService' {
    Context 'When starting web service for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        It 'Should start web service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when web service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting web service for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        It 'Should start web service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when web service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting web service for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        It 'Should start web service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when web service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }
    }

    Context 'When starting web service for Power BI Report Server' -Tag @('Integration_PowerBI') {
        It 'Should start web service using pipeline' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }

        It 'Should be idempotent when web service is already started' {
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $null = & ({ $config | Start-SqlDscRSWebService -Force -ErrorAction 'Stop' })

            # Verify web service is still started
            $verifyConfig = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $verifyConfig.IsWebServiceEnabled | Should-BeTrue
        }
    }
}
