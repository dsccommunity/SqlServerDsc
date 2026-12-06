[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Request-SqlDscRSDatabaseRightsScript' {
    Context 'When generating database rights script for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # Import the preferred module to ensure SMO types are loaded.
            Import-SqlDscPreferredModule -ErrorAction 'Stop'

            # Get the Reporting Services service account from the configuration object.
            $script:serviceAccount = $script:configuration.WindowsServiceIdentityActual
        }

        It 'Should generate the database rights script without throwing' {
            $script:rightsScript = $script:configuration | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName $script:serviceAccount -ErrorAction 'Stop'
        }

        It 'Should return a string containing T-SQL' {
            $script:rightsScript | Should-BeTruthy
            # The script should contain permission grants
            $script:rightsScript | Should-MatchString 'GRANT|CREATE USER|ALTER'
        }
    }

    Context 'When generating database rights script for SQL Server 2019 Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # Import the preferred module to ensure SMO types are loaded.
            Import-SqlDscPreferredModule -ErrorAction 'Stop'

            # Get the Reporting Services service account from the configuration object.
            $script:serviceAccount = $script:configuration.WindowsServiceIdentityActual
        }

        It 'Should generate the database rights script without throwing' {
            $script:rightsScript = $script:configuration | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName $script:serviceAccount -ErrorAction 'Stop'
        }

        It 'Should return a string containing T-SQL' {
            $script:rightsScript | Should-BeTruthy
            $script:rightsScript | Should-MatchString 'GRANT|CREATE USER|ALTER'
        }
    }

    Context 'When generating database rights script for SQL Server 2022 Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # Import the preferred module to ensure SMO types are loaded.
            Import-SqlDscPreferredModule -ErrorAction 'Stop'

            # Get the Reporting Services service account from the configuration object.
            $script:serviceAccount = $script:configuration.WindowsServiceIdentityActual
        }

        It 'Should generate the database rights script without throwing' {
            $script:rightsScript = $script:configuration | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName $script:serviceAccount -ErrorAction 'Stop'
        }

        It 'Should return a string containing T-SQL' {
            $script:rightsScript | Should-BeTruthy
            $script:rightsScript | Should-MatchString 'GRANT|CREATE USER|ALTER'
        }
    }

    Context 'When generating database rights script for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'

            # Import the preferred module to ensure SMO types are loaded.
            Import-SqlDscPreferredModule -ErrorAction 'Stop'

            # Get the Power BI Report Server service account from the configuration object.
            $script:serviceAccount = $script:configuration.WindowsServiceIdentityActual
        }

        It 'Should generate the database rights script without throwing' {
            $script:rightsScript = $script:configuration | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName $script:serviceAccount -ErrorAction 'Stop'
        }

        It 'Should return a string containing T-SQL' {
            $script:rightsScript | Should-BeTruthy
            $script:rightsScript | Should-MatchString 'GRANT|CREATE USER|ALTER'
        }
    }
}
