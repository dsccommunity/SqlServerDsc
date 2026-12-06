[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Install-SqlDscReportingService' -Tag @('Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        $script:temporaryFolder = Get-TemporaryFolder

        # Get the path to the Reporting Services executable
        $reportingServicesExecutable = Join-Path -Path $script:temporaryFolder -ChildPath 'SQLServerReportingServices.exe'
    }

    Context 'When installing Reporting Services' {
        It 'Should run the command without throwing' {
            # Set splatting parameters for Install-SqlDscReportingService
            $installSqlDscReportingServicesParameters = @{
                AcceptLicensingTerms = $true
                MediaPath            = $reportingServicesExecutable
                InstallFolder        = 'C:\Program Files\SSRS'
                Edition              = 'Developer'
                LogPath              = Join-Path -Path $script:temporaryFolder -ChildPath 'SSRS_Install.log'
                SuppressRestart      = $true
                Verbose              = $true
                Force                = $true
            }

            $null = Install-SqlDscReportingService @installSqlDscReportingServicesParameters -ErrorAction 'Stop'
        }

        It 'Should have installed Reporting Services' {
            # Validate the Reporting Services installation
            $reportServerService = Get-Service -Name 'SQLServerReportingServices'

            $reportServerService | Should-BeTruthy
            $reportServerService.Status | Should-Be 'Running'
        }

        It 'Should stop the Reporting Services service' {
            # Stop the Reporting Services service to save memory on the build worker
            $stopServiceResult = Stop-Service -Name 'SQLServerReportingServices' -Force -PassThru -Verbose -ErrorAction 'Stop'

            write-verbose -Message ($stopServiceResult | Out-String) -Verbose

            $stopServiceResult.Status | Should-Be 'Stopped'
        }
    }
}
