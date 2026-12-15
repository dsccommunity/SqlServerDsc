[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    if (-not (Get-Module -Name DscResource.Test -ListAvailable))
    {
        & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
    }

    Import-Module DscResource.Test -ErrorAction 'Stop'
}

Describe 'Invoke-ResourceIntegrationTests' {
    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        Import-Module powershell-yaml -ErrorAction 'Stop'
        $mockRoot = Join-Path $TestDrive 'repository'
        $null = New-Item -Path (Join-Path $mockRoot '.build') -ItemType Directory
        $script:mockRunner = Join-Path $mockRoot '.build/Invoke-ResourceIntegrationTests.ps1'
        Copy-Item -LiteralPath "$PSScriptRoot/../../.build/Invoke-ResourceIntegrationTests.ps1" -Destination $script:mockRunner
        Copy-Item -LiteralPath "$PSScriptRoot/../../build.yaml" -Destination $mockRoot
        $script:mockBuild = Join-Path $mockRoot 'build.ps1'
        @'
param ($Tasks, $PesterTag, $PesterPath, $CodeCoverageThreshold, $BuildInfo)
function Invoke-FixtureBuild
{
    if ($Tasks -eq 'test')
    {
        [pscustomobject]@{
            Configuration = $BuildInfo
            Tag = $PesterTag
            Paths = $PesterPath
            Coverage = $CodeCoverageThreshold
        }
    }
}
Invoke-FixtureBuild
'@ | Set-Content -LiteralPath $script:mockBuild
    }

    AfterAll {
        $env:SqlServerDscCI = $script:previousCI
    }

    It 'Should preserve build configuration and selection while enabling failure gating' {
        $paths = @('setup.Tests.ps1', 'dependent.Tests.ps1')
        $result = & $script:mockRunner -PesterTag 'Fixture' -PesterPath $paths

        $result.Configuration.Pester.Configuration.Run.SkipRemainingOnFailure | Should-Be 'Run'
        $result.Configuration.Pester.Configuration.Should.DisableV5 | Should-BeTrue
        $result.Configuration.Pester.Configuration.TestResult.OutputFormat | Should-Be 'NUnitXML'
        $result.Configuration.BuildWorkflow.test[0] | Should-Be 'Pester_Tests_Stop_On_Fail'
        $result.Tag | Should-Be 'Fixture'
        $result.Paths | Should-BeCollection $paths
        $result.Coverage | Should-Be 0
    }

    It 'Should define the runner without executing tests during build task discovery' {
        $PesterTag = 'PreservedTag'
        $PesterPath = 'preserved.Tests.ps1'
        $result = . $script:mockRunner

        $result | Should-BeNull
        $PesterTag | Should-Be 'PreservedTag'
        $PesterPath | Should-Be 'preserved.Tests.ps1'
        Get-Command -Name Invoke-ResourceIntegrationTests | Should-NotBeNull
    }
}
