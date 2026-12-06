[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Get-SqlDscRSUrlReservation' {
    Context 'When getting URL reservations for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # This test runs after Add-SqlDscRSUrlReservation which adds a test URL reservation
            $script:testUrl = 'http://+:18080'
        }

        It 'Should return URL reservations using pipeline' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return URL reservations using Configuration parameter' {
            $result = Get-SqlDscRSUrlReservation -Configuration $script:configuration -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return result with expected properties' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.HRESULT | Should-Be 0
            $result.PSObject.Properties.Name | Should-ContainCollection 'Application'
            $result.PSObject.Properties.Name | Should-ContainCollection 'UrlString'
        }

        It 'Should contain the test URL reservation for ReportServerWebService' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webServiceIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebService')

            $webServiceIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebService should be in the applications'
            $result.UrlString[$webServiceIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }

        It 'Should contain the test URL reservation for ReportServerWebApp' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webAppIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebApp')

            $webAppIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebApp should be in the applications'
            $result.UrlString[$webAppIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }
    }

    Context 'When getting URL reservations for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # This test runs after Add-SqlDscRSUrlReservation which adds a test URL reservation
            $script:testUrl = 'http://+:18080'
        }

        It 'Should return URL reservations using pipeline' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return URL reservations using Configuration parameter' {
            $result = Get-SqlDscRSUrlReservation -Configuration $script:configuration -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return result with expected properties' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.HRESULT | Should-Be 0
            $result.PSObject.Properties.Name | Should-ContainCollection 'Application'
            $result.PSObject.Properties.Name | Should-ContainCollection 'UrlString'
        }

        It 'Should contain the test URL reservation for ReportServerWebService' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webServiceIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebService')

            $webServiceIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebService should be in the applications'
            $result.UrlString[$webServiceIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }

        It 'Should contain the test URL reservation for ReportServerWebApp' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webAppIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebApp')

            $webAppIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebApp should be in the applications'
            $result.UrlString[$webAppIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }
    }

    Context 'When getting URL reservations for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'

            # This test runs after Add-SqlDscRSUrlReservation which adds a test URL reservation
            $script:testUrl = 'http://+:18080'
        }

        It 'Should return URL reservations using pipeline' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return URL reservations using Configuration parameter' {
            $result = Get-SqlDscRSUrlReservation -Configuration $script:configuration -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return result with expected properties' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.HRESULT | Should-Be 0
            $result.PSObject.Properties.Name | Should-ContainCollection 'Application'
            $result.PSObject.Properties.Name | Should-ContainCollection 'UrlString'
        }

        It 'Should contain the test URL reservation for ReportServerWebService' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webServiceIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebService')

            $webServiceIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebService should be in the applications'
            $result.UrlString[$webServiceIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }

        It 'Should contain the test URL reservation for ReportServerWebApp' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webAppIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebApp')

            $webAppIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebApp should be in the applications'
            $result.UrlString[$webAppIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }
    }

    Context 'When getting URL reservations for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'

            # This test runs after Add-SqlDscRSUrlReservation which adds a test URL reservation
            $script:testUrl = 'http://+:18080'
        }

        It 'Should return URL reservations using pipeline' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return URL reservations using Configuration parameter' {
            $result = Get-SqlDscRSUrlReservation -Configuration $script:configuration -ErrorAction 'Stop'

            $result | Should-BeTruthy
        }

        It 'Should return result with expected properties' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result.HRESULT | Should-Be 0
            $result.PSObject.Properties.Name | Should-ContainCollection 'Application'
            $result.PSObject.Properties.Name | Should-ContainCollection 'UrlString'
        }

        It 'Should contain the test URL reservation for ReportServerWebService' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webServiceIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebService')

            $webServiceIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebService should be in the applications'
            $result.UrlString[$webServiceIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }

        It 'Should contain the test URL reservation for ReportServerWebApp' {
            $result = $script:configuration | Get-SqlDscRSUrlReservation -ErrorAction 'Stop'

            $webAppIndex = [System.Array]::IndexOf($result.Application, 'ReportServerWebApp')

            $webAppIndex | Should-BeGreaterThanOrEqual 0 -Because 'ReportServerWebApp should be in the applications'
            $result.UrlString[$webAppIndex] | Should-Be $script:testUrl -Because 'the test URL reservation should have been added by Add-SqlDscRSUrlReservation integration test'
        }
    }
}
