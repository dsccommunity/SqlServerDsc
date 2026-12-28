[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSVersion' {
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

        It 'Should return the same version by name, by ID, and from a setup configuration' {
            $instance = Get-SqlDscInstalledInstance -InstanceName $instanceName -ServiceType 'ReportingServices' -ErrorAction 'Stop'
            $version = Get-SqlDscRSVersion -InstanceName $instanceName -ErrorAction 'Stop'
            $versionById = Get-SqlDscRSVersion -InstanceId $instance.InstanceId -ErrorAction 'Stop'
            $versionFromSetup = Get-SqlDscRSSetupConfiguration -InstanceName $instanceName -Property 'CurrentVersion' -ErrorAction 'Stop' |
                Get-SqlDscRSVersion -ErrorAction 'Stop'

            $version | Should-HaveType ([System.Version])
            $versionById | Should-Be $version
            $versionFromSetup | Should-Be $version
        }
    }
}
