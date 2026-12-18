[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    if ($env:TEST_CONFIGURATION -in @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_PowerBI'))
    {
        $env:ReportingServicesMediaPath = (
            Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION -ReportingServices
        ).FullName
    }

    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlRSSetup'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '..\..\TestHelpers\CommonTestHelper.psm1')

    $script:dscResourceFriendlyName = 'SqlRSSetup'

    . $initializeResourceTest

    $null = Get-Item -LiteralPath $ConfigurationData.AllNodes.MediaPath -ErrorAction 'Stop'

}

AfterAll {
    . $restoreResourceTest

    Get-Module -Name 'CommonTestHelper' -All | Remove-Module -Force
}

<#
    Run only for standalone versions of Microsoft SQL Server Reporting Services.
    Older versions of Reporting Services (eg. 2016) are integration tested in
    separate tests (part of resource SqlSetup).

    TODO: Remove the `-Skip` on AppVeyor when the build image can support this integration test.
#>
Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_PowerBI') -Skip:([System.Boolean] $env:APPVEYOR) {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"

        # Allow time for RunAs profile cleanup after the LCM becomes idle (issue #2532).
        $runAsProfileDelaySeconds = 1
    }

    <#
        Skips on AppVeyor because the build image already has a different version
        of Microsoft SQL Server Reporting Services installed.
    #>
    Context ('When using configuration <_>') -Skip:([System.Boolean] $env:APPVEYOR) -ForEach @(
        "$($script:dscResourceName)_InstallReportingServicesAsUser_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath                       = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData                = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                    -and $_.ResourceId -eq $resourceId
            }

            ## Uncomment this line to see the registry key values.
            #Write-Verbose -Message ((reg query "HKLM\SOFTWARE\Microsoft\Microsoft SQL Server" /s) | Out-String) -Verbose

            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.InstallFolder | Should-Be $ConfigurationData.AllNodes.InstallFolder
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -Skip:([System.Boolean] $env:APPVEYOR) -ForEach @(
        "$($script:dscResourceName)_StopReportingServicesInstance_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }
    }
}
