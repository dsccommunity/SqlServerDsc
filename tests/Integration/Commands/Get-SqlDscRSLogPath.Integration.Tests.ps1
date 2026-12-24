[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSLogPath' {
    Context 'When the setup configuration contains the log path' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should return the selected log path from the pipeline' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'ErrorDumpDirectory' -ErrorAction 'Stop' |
                Get-SqlDscRSLogPath -ErrorAction 'Stop'

            $result | Should-Be 'C:\Program Files\SSRS\SSRS\LogFiles'
        }
    }

    Context 'When getting the log path for SQL Server Reporting Services instance' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should return the correct log path for SSRS instance' {
            $result = Get-SqlDscRSLogPath -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-Be 'C:\Program Files\SSRS\SSRS\LogFiles'
            Test-Path -Path $result | Should-BeTrue
        }

        It 'Should return a path that contains log files' {
            $logPath = Get-SqlDscRSLogPath -InstanceName 'SSRS' -ErrorAction 'Stop'

            $logFiles = Get-ChildItem -Path $logPath -Filter '*.log' -ErrorAction 'Stop'

            # After initialization, there should be log files
            $logFiles | Should-BeTruthy
        }

        It 'Should work with pipeline input from Get-SqlDscRSConfiguration' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' | Get-SqlDscRSLogPath -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-Be 'C:\Program Files\SSRS\SSRS\LogFiles'
            Test-Path -Path $result | Should-BeTrue
        }
    }

    Context 'When getting the log path for Power BI Report Server instance' -Tag @('Integration_PowerBI') {
        # cSpell: ignore PBIRS
        It 'Should return the correct log path for PBIRS instance' {
            $result = Get-SqlDscRSLogPath -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-Be 'C:\Program Files\PBIRS\PBIRS\LogFiles'
            Test-Path -Path $result | Should-BeTrue
        }

        It 'Should return a path that contains log files' {
            $logPath = Get-SqlDscRSLogPath -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $logFiles = Get-ChildItem -Path $logPath -Filter '*.log' -ErrorAction 'Stop'

            # After initialization, there should be log files
            $logFiles | Should-BeTruthy
        }

        It 'Should work with pipeline input from Get-SqlDscRSConfiguration' {
            $result = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop' | Get-SqlDscRSLogPath -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-Be 'C:\Program Files\PBIRS\PBIRS\LogFiles'
            Test-Path -Path $result | Should-BeTrue
        }
    }

    Context 'When trying to get the log path for a non-existent instance' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSLogPath -InstanceName 'NonExistentInstance' -ErrorAction 'Stop' } | Should-Throw
        }
    }
}
