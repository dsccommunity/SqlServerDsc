[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Install-SqlDscPowerBIReportServer' -Tag @('Integration_PowerBI') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        $script:temporaryFolder = Get-TemporaryFolder

        # Get the path to the Power BI Report Server executable
        $powerBIReportServerExecutable = Join-Path -Path $script:temporaryFolder -ChildPath 'PowerBIReportServer.exe'
    }

    Context 'When installing Power BI Report Server' {
        It 'Should run the command without throwing' {
            # Set splatting parameters for Install-SqlDscPowerBIReportServer
            $installSqlDscBIReportServerParameters = @{
                AcceptLicensingTerms = $true
                MediaPath            = $powerBIReportServerExecutable
                InstallFolder        = 'C:\Program Files\PBIRS'
                Edition              = 'Developer'
                LogPath              = Join-Path -Path $script:temporaryFolder -ChildPath 'PowerBIReportServer_Install.log'
                SuppressRestart      = $true
                Verbose              = $true
                Force                = $true
            }

            $null = Install-SqlDscPowerBIReportServer @installSqlDscBIReportServerParameters -ErrorAction 'Stop'
        }

        It 'Should have installed Power BI Report Server' {
            # Validate the Power BI Report Server installation
            $reportServerService = Get-Service -Name 'PowerBIReportServer'

            $reportServerService | Should-BeTruthy
            $reportServerService.Status | Should-Be 'Running'
        }
    }
}
