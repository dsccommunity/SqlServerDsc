[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Set-SqlDscRSVirtualDirectory' {
    Context 'When setting virtual directory for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should set virtual directory for ReportServerWebService using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportServer | Should-Be 'ReportServer'
        }

        It 'Should set virtual directory for ReportServerWebApp using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebApp' -VirtualDirectory 'Reports' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportManager | Should-Be 'Reports'
        }
    }

    Context 'When setting virtual directory for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should set virtual directory for ReportServerWebService using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportServer | Should-Be 'ReportServer'
        }

        It 'Should set virtual directory for ReportServerWebApp using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebApp' -VirtualDirectory 'Reports' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportManager | Should-Be 'Reports'
        }
    }

    Context 'When setting virtual directory for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should set virtual directory for ReportServerWebService using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportServer | Should-Be 'ReportServer'
        }

        It 'Should set virtual directory for ReportServerWebApp using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebApp' -VirtualDirectory 'Reports' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportManager | Should-Be 'Reports'
        }
    }

    Context 'When setting virtual directory for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
        }

        It 'Should set virtual directory for ReportServerWebService using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebService' -VirtualDirectory 'ReportServer' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportServer | Should-Be 'ReportServer'
        }

        It 'Should set virtual directory for ReportServerWebApp using pipeline' {
            $null = & ({ $script:configuration | Set-SqlDscRSVirtualDirectory -Application 'ReportServerWebApp' -VirtualDirectory 'Reports' -Force -ErrorAction 'Stop' })

            # Verify the virtual directory was set
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $config.VirtualDirectoryReportManager | Should-Be 'Reports'
        }
    }
}
