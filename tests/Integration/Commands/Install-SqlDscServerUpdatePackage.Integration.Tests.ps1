[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Script Analyzer does not recognize Pester test variables.')]
param ()

Describe 'Install-SqlDscServerUpdatePackage' -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SCENARIO -ne 'Cu') {
    Context 'When CU1 is approved for the isolated SQL Server 2022 instance' {
        It 'Should update the instance from RTM to CU1 and keep it there on repetition' {
            $package = & "$PSScriptRoot/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'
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
            & "$PSScriptRoot/Scripts/Assert-CISqlServerUpdate.ps1" -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm'

            $result = Install-SqlDscServerUpdatePackage @installParameters
            $buildParameters = @{
                ExpectedVersion   = [System.Version] '16.0.4003.1'
                ExpectedKB        = 'KB5022375'
                ExpectedBranch    = 'CumulativeUpdate'
                RemainingCoverage = 'Verification of CU1 and the CU14 and CU14 + GDR scenarios'
            }
            & "$PSScriptRoot/Scripts/Assert-CISqlServerUpdate.ps1" @buildParameters -Result $result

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
