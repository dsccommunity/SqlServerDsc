[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Uninstall-SqlDscPowerBIReportServer' -Tag @('Integration_PowerBI') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        # Starting the Power BI Report Server service prior to running tests.
        Start-Service -Name 'PowerBIReportServer' -Verbose -ErrorAction 'Stop'

        $script:temporaryFolder = Get-TemporaryFolder

        # Get the path to the Power BI Report Server executable
        $powerBIReportServerExecutable = Join-Path -Path $script:temporaryFolder -ChildPath 'PowerBIReportServer.exe'
    }

    It 'Should have the BI Report Server service running' {
        $getServiceResult = Get-Service -Name 'PowerBIReportServer' -ErrorAction 'Stop'

        $getServiceResult.Status | Should-Be 'Running'
    }

    Context 'When uninstalling BI Report Server' {
        It 'Should run the command without throwing' {
            # Set splatting parameters for Uninstall-SqlDscPowerBIReportServer
            $uninstallSqlDscBIReportServerParameters = @{
                MediaPath       = $powerBIReportServerExecutable
                LogPath         = Join-Path -Path $script:temporaryFolder -ChildPath 'SSRS_Uninstall.log'
                SuppressRestart = $true
                Verbose         = $true
                ErrorAction     = 'Stop'
                Force           = $true
            }

            $null = Uninstall-SqlDscPowerBIReportServer @uninstallSqlDscBIReportServerParameters
        }

        It 'Should not have a Power BI Report Server service' {
            Get-Service -Name 'PowerBIReportServer' -ErrorAction 'Ignore' | Should-BeFalsy
        }
    }
}
