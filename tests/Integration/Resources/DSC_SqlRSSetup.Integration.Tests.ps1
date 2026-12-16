[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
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

    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlRSSetup'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName).config.ps1"
    . $configFile

    Import-Module -Name "$PSScriptRoot/../../TestHelpers/DscReplay.psm1" -ErrorAction Stop
    $script:monitorPath = "$PSScriptRoot/../../TestHelpers/Invoke-DscReplayMonitor.ps1"
    $script:profileWatcher = $null
    if ($env:DSC_REPLAY_DELAY_SECONDS)
    {
        $watcherPath = "$PSScriptRoot/../../TestHelpers/Watch-DscReplayProfile.ps1"
        $script:profileWatcher = Start-Job -FilePath $watcherPath -ArgumentList 'SqlInstall' -ErrorAction Continue
    }

    # Download the installer for the selected Reporting Services version.
    if (-not (Test-Path -Path $ConfigurationData.AllNodes.MediaPath))
    {
        if (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2017')
        {
            $script:mockSourceMediaDisplayName = 'Microsoft SQL Server Reporting Services (October 2017)'
            $script:mockSourceMediaUrl = 'https://download.microsoft.com/download/E/6/4/E6477A2A-9B58-40F7-8AD6-62BB8491EA78/SQLServerReportingServices.exe'
        }

        if (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2019')
        {
            <#
                The version below is what the MS download page said, but the .exe is
                reporting 15.0.8434.2956 when used in the integration test.
            #>
            $script:mockSourceMediaDisplayName = 'Microsoft SQL Server 2019 Reporting Services (15.0.1102.1047 - 2/6/2023)'
            $script:mockSourceMediaUrl = 'https://download.microsoft.com/download/1/a/a/1aaa9177-3578-4931-b8f3-373b24f63342/SQLServerReportingServices.exe'
        }

        if (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2022')
        {
            <#
                The version below is what the MS download page said, but the .exe is
                reporting 15.0.7842.32355 when used in the integration test.
            #>
            $script:mockSourceMediaDisplayName = 'Microsoft SQL Server 2022 Reporting Services (16.0.1113.11 - 11/23/2022)'
            $script:mockSourceMediaUrl = 'https://download.microsoft.com/download/8/3/2/832616ff-af64-42b5-a0b1-5eb07f71dec9/SQLServerReportingServices.exe'
        }

        if (Test-ContinuousIntegrationTaskCategory -Category 'Integration_PowerBI')
        {
            # https://sqlserverbuilds.blogspot.com/2021/04/power-bi-report-server-versions.html
            $script:mockSourceMediaDisplayName = 'Power BI Report Server 15.0.1117.98 - 2025-01-22'
            $script:mockSourceMediaUrl = 'https://download.microsoft.com/download/2/7/3/2739a88a-4769-4700-8748-1a01ddf60974/PowerBIReportServer.exe'
        }

        Write-Verbose -Message ('Start downloading the {1} executable at {0}.' -f (Get-Date -Format 'yyyy-MM-dd hh:mm:ss'), $script:mockSourceMediaDisplayName) -Verbose

        Save-DscReplayMedia -Uri $script:mockSourceMediaUrl -Path $ConfigurationData.AllNodes.MediaPath -ErrorAction Stop

        $installerHash = Get-FileHash -Path $ConfigurationData.AllNodes.MediaPath -Algorithm SHA256 -ErrorAction Stop
        Write-Verbose -Message ('Installer SHA256 hash {0}.' -f $installerHash.Hash) -Verbose

        Write-Verbose -Message ('Finished downloading the {1} executable at {0}.' -f (Get-Date -Format 'yyyy-MM-dd hh:mm:ss'), $script:mockSourceMediaDisplayName) -Verbose
    }
    else
    {
        Write-Verbose -Message ('{0} executable is already downloaded' -f $script:mockSourceMediaDisplayName) -Verbose
    }
}

AfterAll {
    if ($script:profileWatcher)
    {
        Stop-Job -Job $script:profileWatcher -ErrorAction Continue
        Receive-Job -Job $script:profileWatcher -ErrorAction Continue | ForEach-Object -Process {
            Write-Information -InformationAction Continue -MessageData $_
        }
        Remove-Job -Job $script:profileWatcher -Force -ErrorAction Continue
    }

    Restore-TestEnvironment -TestEnvironment $script:testEnvironment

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
            $script:applyEnded = $null
            $script:getEnded = $null
            $script:testPassed = $false
        }

        AfterAll {
            $failed = $null -eq $script:applyEnded -or $null -eq $script:getEnded -or -not $script:testPassed
            & $script:monitorPath -Action Stop -Failed:$failed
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

            & $script:monitorPath -Action Start
            $null = Start-DscConfiguration @startDscConfigurationParameters
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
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
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
            $script:testPassed = $true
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
