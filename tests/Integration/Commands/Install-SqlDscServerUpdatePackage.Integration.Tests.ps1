[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Script Analyzer does not recognize Pester test variables.')]
param ()

Describe 'Install-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'CommandsCu') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    }

    Context 'When CU1 is approved for the isolated SQL Server 2022 instance' {
        It 'Should update the instance from RTM to CU1 and keep it there on repetition' {
            $package = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'
            $installParameters = @{
                FilePath              = $package.FullName
                InstanceName          = $env:SQLSERVICING_INSTANCE
                ExpectedVersion       = [System.Version] '16.0.4003.1'
                AllowCumulativeUpdate = $true
                AcceptLicensingTerms  = $true
                Force                 = $true
                ErrorAction           = 'Stop'
            }

            $null = Install-SqlDscServerUpdatePackage @installParameters -WhatIf
            Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm' -ErrorAction 'Stop'

            $result = Install-SqlDscServerUpdatePackage @installParameters
            $buildParameters = @{
                ExpectedVersion   = [System.Version] '16.0.4003.1'
                ExpectedKB        = 'KB5022375'
                ExpectedBranch    = 'CumulativeUpdate'
            }
            Assert-MockSqlServerUpdate @buildParameters -Result $result -ErrorAction 'Stop'

            $result.Status | Should-Be 'Installed'
            $result.ExitCode | Should-Be 0
            $result.InstanceName | Should-Be $env:SQLSERVICING_INSTANCE
            $result.PreviousVersion | Should-Be ([System.Version] '16.0.1000.6')
            $result.InstalledVersion | Should-Be ([System.Version] '16.0.4003.1')
            Test-Path -LiteralPath $package.FullName | Should-BeTrue

            $repeatResult = Install-SqlDscServerUpdatePackage @installParameters
            $repeatResult.Status | Should-Be 'AlreadyInstalled'
            $repeatResult.ExitCode | Should-BeNull
        }
    }
}
