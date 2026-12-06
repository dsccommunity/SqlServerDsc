[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Set-SqlDscRSSmtpConfiguration' {
    Context 'When setting SMTP configuration for SQL Server Reporting Services' -Tag @('Integration_SQL2017_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when called with valid parameters' {
            # Test with minimal parameters that won't actually configure email
            # We use a test SMTP server that doesn't exist to avoid sending actual emails
            $null = $script:configuration | Set-SqlDscRSSmtpConfiguration -SmtpServer 'localhost' -SenderEmailAddress 'test@example.com' -Force -ErrorAction 'Stop'
        }
    }

    Context 'When setting SMTP configuration for SQL Server Reporting Services' -Tag @('Integration_SQL2019_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when called with valid parameters' {
            $null = $script:configuration | Set-SqlDscRSSmtpConfiguration -SmtpServer 'localhost' -SenderEmailAddress 'test@example.com' -Force -ErrorAction 'Stop'
        }
    }

    Context 'When setting SMTP configuration for SQL Server Reporting Services' -Tag @('Integration_SQL2022_RS') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when called with valid parameters' {
            $null = $script:configuration | Set-SqlDscRSSmtpConfiguration -SmtpServer 'localhost' -SenderEmailAddress 'test@example.com' -Force -ErrorAction 'Stop'
        }
    }

    Context 'When setting SMTP configuration for Power BI Report Server' -Tag @('Integration_PowerBI') {
        BeforeAll {
            $script:configuration = Get-SqlDscRSConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
        }

        It 'Should not throw when called with valid parameters' {
            $null = $script:configuration | Set-SqlDscRSSmtpConfiguration -SmtpServer 'localhost' -SenderEmailAddress 'test@example.com' -Force -ErrorAction 'Stop'
        }
    }
}
