[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdate'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

Describe "$($script:dscResourceName)_Integration" -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'LcmGdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscResourceFriendlyName = 'SqlServerUpdate'

        . $initializeResourceTest
    }

    AfterAll {
        . $restoreResourceTest
    }

    It 'Should enforce the approved GDR and remain compliant on a second application' {
        Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm' -ErrorAction 'Stop'

        $fixture = Save-MockSqlServerUpdatePackage -KB 'KB5042211' -ErrorAction 'Stop'
        Copy-Item -LiteralPath $fixture.FullName -Destination $env:SQLSERVICING_APPROVED_PATH -ErrorAction 'Stop'

        $configurationParameters = @{
            OutputPath        = $TestDrive
            ConfigurationData = @{
                AllNodes = @(
                    @{
                        NodeName         = 'localhost'
                        InstanceName     = $env:SQLSERVICING_INSTANCE
                        PackageDirectory = $env:SQLSERVICING_APPROVED_PATH
                    }
                )
            }
            ErrorAction       = 'Stop'
        }

        $null = DSC_SqlServerUpdate_Gdr_Config @configurationParameters
        $referenceConfiguration = Join-Path -Path $TestDrive -ChildPath 'localhost.mof'
        $referenceResult = Test-DscConfiguration -ReferenceConfiguration $referenceConfiguration -ErrorAction 'Stop'
        $referenceResult.InDesiredState | Should-BeFalse

        $startParameters = @{
            Path         = $TestDrive
            ComputerName = 'localhost'
            Wait         = $true
            Force        = $true
            ErrorAction  = 'Stop'
        }

        $null = Start-DscConfiguration @startParameters
        Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1125.1' -ExpectedKB 'KB5042211' -ExpectedBranch 'Gdr' -RemainingCoverage 'LCM state and repeated enforcement' -ErrorAction 'Stop'

        $result = Get-DscConfiguration -ErrorAction 'Stop' |
            Where-Object -FilterScript { $_.ResourceId -eq '[SqlServerUpdate]ApprovedUpdate' }
        $result.InstanceName | Should-Be $env:SQLSERVICING_INSTANCE
        $result.InstalledVersion | Should-Be '16.0.1125.1'
        $result.ServicingBranch | Should-Be 'Gdr'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

        $null = Start-DscConfiguration @startParameters
        Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1125.1' -ExpectedKB 'KB5042211' -ExpectedBranch 'Gdr' -ErrorAction 'Stop'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'
    }
}
