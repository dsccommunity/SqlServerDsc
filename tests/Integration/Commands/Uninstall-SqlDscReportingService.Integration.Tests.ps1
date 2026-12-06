[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Uninstall-SqlDscReportingService' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022') {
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

    Context 'When uninstalling Reporting Services' {
        It 'Should run the command without throwing' {
            # Set splatting parameters for Uninstall-SqlDscReportingService
            $uninstallSqlDscReportingServiceParameters = @{
                MediaPath       = $reportingServicesExecutable
                LogPath         = Join-Path -Path $script:temporaryFolder -ChildPath 'SSRS_Uninstall.log'
                SuppressRestart = $true
                Verbose         = $true
                ErrorAction     = 'Stop'
                Force           = $true
            }

            $null = Uninstall-SqlDscReportingService @uninstallSqlDscReportingServiceParameters
        }

        It 'Should not have a SQL Server Reporting Services service' {
            Get-Service -Name 'SQLServerReportingServices' -ErrorAction 'Ignore' | Should-BeFalsy
        }
    }
}
