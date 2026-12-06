[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Repair-SqlDscReportingService' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        # Starting the Power BI Report Server service prior to running tests.
        Start-Service -Name 'SQLServerReportingServices' -Verbose -ErrorAction 'Stop'

        $script:temporaryFolder = Get-TemporaryFolder

        # Get the path to the Reporting Services executable
        $reportingServicesExecutable = Join-Path -Path $script:temporaryFolder -ChildPath 'SQLServerReportingServices.exe'
    }

    It 'Should have the Reporting Services service running' {
        $getServiceResult = Get-Service -Name 'SQLServerReportingServices' -ErrorAction 'Stop'

        $getServiceResult.Status | Should-Be 'Running'
    }

    Context 'When repairing Reporting Services' {
        It 'Should run the repair command without throwing' {
            # Set splatting parameters for Repair-SqlDscReportingService
            $repairSqlDscReportingServiceParameters = @{
                AcceptLicensingTerms = $true
                MediaPath            = $reportingServicesExecutable
                LogPath              = Join-Path -Path $script:temporaryFolder -ChildPath 'SSRS_Repair.log'
                SuppressRestart      = $true
                Verbose              = $true
                ErrorAction          = 'Stop'
                Force                = $true
            }

            $null = Repair-SqlDscReportingService @repairSqlDscReportingServiceParameters
        }

        It 'Should still have the SQL Server Reporting Services service running after repair' {
            $getServiceResult = Get-Service -Name 'SQLServerReportingServices' -ErrorAction 'Stop'

            $getServiceResult | Should-BeTruthy
            $getServiceResult.Status | Should-Be 'Running'
        }
    }
}
