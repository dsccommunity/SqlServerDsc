[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdate'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

Describe "$($script:dscResourceName)_Integration" -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'LcmGdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscResourceFriendlyName = 'SqlServerUpdate'

        . $initializeResourceTest
        Import-Module -Name $script:moduleName -ErrorAction 'Stop'

        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    }

    AfterAll {
        . $restoreResourceTest
    }

    It 'Should enforce the approved GDR and remain compliant on a second application' {
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

        $expectedBuild = @{
            InstanceName            = $env:SQLSERVICING_INSTANCE
            ExpectedVersion         = '16.0.1000.6'
            ExpectedServicingBranch = 'Rtm'
        }

        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'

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
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

        $expectedBuild = @{
            InstanceName            = $env:SQLSERVICING_INSTANCE
            ExpectedVersion         = '16.0.1125.1'
            ExpectedKB              = 'KB5042211'
            ExpectedServicingBranch = 'Gdr'
        }

        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'

        $result = Get-DscConfiguration -ErrorAction 'Stop' |
            Where-Object -FilterScript { $_.ResourceId -eq '[SqlServerUpdate]ApprovedUpdate' }
        $result.InstanceName | Should-Be $env:SQLSERVICING_INSTANCE
        $result.InstalledVersion | Should-Be '16.0.1125.1'
        $result.ServicingBranch | Should-Be 'Gdr'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

        $null = Start-DscConfiguration @startParameters
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse
        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'
    }
}
