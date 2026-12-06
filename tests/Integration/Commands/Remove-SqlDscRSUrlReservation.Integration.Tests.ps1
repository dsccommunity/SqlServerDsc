[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Remove-SqlDscRSUrlReservation' {
    Context 'When removing URL reservation for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            # Use a unique port for testing to avoid conflicts
            $script:testPort = 18080
            $script:testUrl = "http://+:$script:testPort"
        }

        It 'Should remove URL reservation using pipeline' {
            $null = & ({ $script:configuration | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $script:testUrl -Force -ErrorAction 'Stop' })

            # Verify the URL was removed
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $reservations = $config | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $reservations.UrlReservations | Should-NotContainCollection $script:testUrl
        }
    }

    Context 'When removing URL reservation for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            # Use a unique port for testing to avoid conflicts
            $script:testPort = 18080
            $script:testUrl = "http://+:$script:testPort"
        }

        It 'Should remove URL reservation using pipeline' {
            $null = & ({ $script:configuration | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $script:testUrl -Force -ErrorAction 'Stop' })

            # Verify the URL was removed
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $reservations = $config | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $reservations.UrlReservations | Should-NotContainCollection $script:testUrl
        }
    }

    Context 'When removing URL reservation for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS'

            # Use a unique port for testing to avoid conflicts
            $script:testPort = 18080
            $script:testUrl = "http://+:$script:testPort"
        }

        It 'Should remove URL reservation using pipeline' {
            $null = & ({ $script:configuration | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $script:testUrl -Force -ErrorAction 'Stop' })

            # Verify the URL was removed
            $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
            $reservations = $config | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $reservations.UrlReservations | Should-NotContainCollection $script:testUrl
        }
    }

    Context 'When removing URL reservation for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'

            # Use a unique port for testing to avoid conflicts
            $script:testPort = 18080
            $script:testUrl = "http://+:$script:testPort"
        }

        It 'Should remove URL reservation for PBIRS using pipeline' {
            $null = & ({ $script:configuration | Remove-SqlDscRSUrlReservation -Application 'ReportServerWebService' -UrlString $script:testUrl -Force -ErrorAction 'Stop' })

            # Verify the URL was removed
            $config = Get-SqlDscRSConfiguration -InstanceName 'PBIRS'
            $reservations = $config | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $reservations.UrlReservations | Should-NotContainCollection $script:testUrl
        }
    }
}
