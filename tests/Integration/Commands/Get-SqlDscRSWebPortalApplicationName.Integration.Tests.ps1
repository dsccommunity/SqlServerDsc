[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSWebPortalApplicationName' {
    Context 'When a report server is installed' -Tag @('Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
        BeforeAll {
            $instanceName = if ($env:TEST_CONFIGURATION -eq 'Integration_PowerBI')
            {
                'PBIRS'
            }
            else
            {
                'SSRS'
            }
        }

        It 'Should return the web portal application name from the installed version' {
            $version = Get-SqlDscRSVersion -InstanceName $instanceName -ErrorAction 'Stop'
            $result = Get-SqlDscRSWebPortalApplicationName -Version $version -ErrorAction 'Stop'

            $result | Should-Be 'ReportServerWebApp'
        }

        It 'Should return the web portal application name from the selected setup property' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName $instanceName -Property 'CurrentVersion' -ErrorAction 'Stop' |
                Get-SqlDscRSWebPortalApplicationName -ErrorAction 'Stop'

            $result | Should-Be 'ReportServerWebApp'
        }
    }
}
