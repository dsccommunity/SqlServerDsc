[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

Describe "$($script:dscResourceName)_Integration" -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'LcmGdr') {
    BeforeAll {
        $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'

        . $initializeResourceTest
    }

    AfterAll {
        . $restoreResourceTest
    }

    It 'Should stage and withdraw one approved update without changing adjacent files' {
        $destinationPath = Join-Path -Path $TestDrive -ChildPath 'SQLServer2022-KB5042211-x64.exe'
        $adjacentPath = Join-Path -Path $TestDrive -ChildPath 'readme.txt'
        Set-Content -LiteralPath $adjacentPath -Value 'Approved packages' -ErrorAction 'Stop'

        $configurationParameters = @{
            OutputPath        = $TestDrive
            ConfigurationData = @{
                AllNodes = @(
                    @{
                        NodeName        = 'localhost'
                        DestinationPath = $destinationPath
                    }
                )
            }
            ErrorAction       = 'Stop'
        }

        $referenceConfiguration = Join-Path -Path $TestDrive -ChildPath 'localhost.mof'
        $startParameters = @{
            Path         = $TestDrive
            ComputerName = 'localhost'
            Wait         = $true
            Force        = $true
            ErrorAction  = 'Stop'
        }

        $null = DSC_SqlServerUpdatePackageFile_Present_Config @configurationParameters
        $referenceResult = Test-DscConfiguration -ReferenceConfiguration $referenceConfiguration -ErrorAction 'Stop'
        $referenceResult.InDesiredState | Should-BeFalse

        $null = Start-DscConfiguration @startParameters
        $result = Get-DscConfiguration -ErrorAction 'Stop' |
            Where-Object -FilterScript { $_.ResourceId -eq '[SqlServerUpdatePackageFile]ApprovedPackage' }
        $result.DestinationPath | Should-Be $destinationPath
        $result.KB | Should-Be 'KB5042211'
        $result.Ensure | Should-Be 'Present'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

        $timestamp = (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc
        $null = Start-DscConfiguration @startParameters
        (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc | Should-Be $timestamp
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

        $null = DSC_SqlServerUpdatePackageFile_Absent_Config @configurationParameters
        $referenceResult = Test-DscConfiguration -ReferenceConfiguration $referenceConfiguration -ErrorAction 'Stop'
        $referenceResult.InDesiredState | Should-BeFalse

        $null = Start-DscConfiguration @startParameters
        $result = Get-DscConfiguration -ErrorAction 'Stop' |
            Where-Object -FilterScript { $_.ResourceId -eq '[SqlServerUpdatePackageFile]ApprovedPackage' }
        $result.DestinationPath | Should-Be $destinationPath
        $result.Ensure | Should-Be 'Absent'
        Test-Path -LiteralPath $destinationPath | Should-BeFalse
        Get-Content -LiteralPath $adjacentPath -ErrorAction 'Stop' | Should-Be 'Approved packages'
        Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'
    }
}
