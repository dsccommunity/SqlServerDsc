[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Resolve dependencies if the noop task has not run.
                & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            $previousErrorActionPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Stop'
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
            $ErrorActionPreference = $previousErrorActionPreference
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

Describe 'Integration media discovery execution' {
    BeforeDiscovery {
        $mockScenarios = @(
            @{ Scenario = 'SqlFailure'; Category = 'Integration_SQL2019'; Passed = 0; Failed = 0; Containers = 2; Requests = 3; Runtime = $false }
            @{ Scenario = 'IndependentDownload'; Category = 'Integration_SQL2019'; Passed = 1; Failed = 0; Containers = 2; Requests = 3; Runtime = $false }
            @{ Scenario = 'ReportingFailure'; Category = 'Integration_SQL2019_RS'; Passed = 0; Failed = 0; Containers = 2; Requests = 4; Runtime = $false }
            @{ Scenario = 'ResourceReportingFailure'; Category = 'Integration_SQL2019'; Passed = 1; Failed = 0; Containers = 1; Requests = 4; Runtime = $false }
            @{ Scenario = 'UnknownCategory'; Category = 'Unknown'; Passed = 0; Failed = 0; Containers = 2; Requests = 0; Runtime = $false }
            @{ Scenario = 'IndependentFailure'; Category = 'Integration_SQL2019'; Passed = 1; Failed = 1; Containers = 0; Requests = 1; Runtime = $true }
            @{ Scenario = 'Success'; Category = 'Integration_SQL2019_RS'; Passed = 2; Failed = 0; Containers = 0; Requests = 2; Runtime = $true }
            @{ Scenario = 'PowerBISuccess'; Category = 'Integration_PowerBI'; Passed = 2; Failed = 0; Containers = 0; Requests = 2; Runtime = $true }
        )
    }

    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        $script:mockPowerShellPath = (Get-Process -Id $PID).Path
        $script:mockPesterPath = (Get-Module -Name Pester).Path
        $script:mockHelperPath = (Resolve-Path "$PSScriptRoot/../TestHelpers/IntegrationMediaDownload.psm1").Path
        $script:mockHookPath = (Resolve-Path "$PSScriptRoot/../Integration/Pester.BeforeContainer.ps1").Path
        $script:mockIndependentHookPath = (Resolve-Path "$PSScriptRoot/../Integration/Commands/Independent/Pester.BeforeContainer.ps1").Path
        $tokens = $null
        $parseErrors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            "$PSScriptRoot/../Integration/Resources/DSC_SqlRSSetup.Integration.Tests.ps1", [ref] $tokens, [ref] $parseErrors)
        $script:mockResourceRequest = $ast.Find({
            param ($node)
            $node -is [System.Management.Automation.Language.CommandAst] -and
            $node.GetCommandName() -eq 'Initialize-SqlIntegrationMedia'
        }, $true).Extent.Text
        if (-not $script:mockResourceRequest) { throw 'Missing Reporting Services discovery acquisition.' }

        $script:mockRunnerPath = Join-Path $TestDrive 'Invoke-Fixture.ps1'
        @'
param ($PesterPath, $HelperPath, $FixturePath, $ResultPath, $Scenario, $Category)
function Invoke-Fixture
{
    $ErrorActionPreference = 'Stop'
    $env:TEST_CONFIGURATION = $Category
    $env:TEMP = $FixturePath
    $env:TMP = $FixturePath
    $env:TMPDIR = $FixturePath
    Import-Module -Name $PesterPath -ErrorAction Stop
    Import-Module -Name $HelperPath -Force -ErrorAction Stop
    $mockState = @{ Scenario = $Scenario; Requests = 0; Delays = @() }
    # Install the transport stub before Pester enters discovery. No Pester
    # internals or real downloads are involved, and the child is disposable.
    & (Get-Module IntegrationMediaDownload) {
        param ($state)
        $script:mockState = $state
        function script:Open-SqlIntegrationMediaResponse {
            param ([System.Uri] $Uri)
            $script:mockState.Requests++
            if (($script:mockState.Scenario -in @('SqlFailure', 'IndependentDownload') -and $Uri.AbsolutePath.EndsWith('.iso')) -or
                ($script:mockState.Scenario -in @('ReportingFailure', 'ResourceReportingFailure') -and $Uri.AbsolutePath.EndsWith('.exe')))
            {
                throw [System.Net.WebException]::new('Fixture receive failure', $null, [System.Net.WebExceptionStatus]::ReceiveFailure, $null)
            }
            $response = [pscustomobject] @{ ContentLength = 8 }
            $response | Add-Member -MemberType ScriptMethod -Name GetResponseStream -Value {
                [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('complete'))
            }
            $response | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $null = 1 }
            return $response
        }
        function script:Start-Sleep {
            param ($Seconds)
            $script:mockState.Delays += $Seconds
        }
    } $mockState
    $pesterConfiguration = New-PesterConfiguration
    $pesterConfiguration.Run.Path = $FixturePath
    $pesterConfiguration.Run.RepoRoot = $FixturePath
    $pesterConfiguration.Run.PassThru = $true
    $pesterConfiguration.Run.Exit = $false
    $pesterConfiguration.Run.Throw = $false
    $pesterConfiguration.Should.DisableV5 = $true
    $pesterConfiguration.TestRegistry.Enabled = $false
    $pesterConfiguration.Output.Verbosity = 'None'
    $pesterConfiguration.Output.CIFormat = 'None'
    $result = Invoke-Pester -Configuration $pesterConfiguration
    [pscustomobject]@{
        Result = $result.Result
        Passed = $result.PassedCount
        Failed = $result.FailedCount
        Containers = $result.FailedContainersCount
        Requests = $mockState.Requests
        Delays = @($mockState.Delays)
    } | ConvertTo-Json | Set-Content -LiteralPath $ResultPath -Encoding UTF8
}
Invoke-Fixture
exit 0
'@ | Set-Content -LiteralPath $script:mockRunnerPath -Encoding UTF8
    }

    AfterAll {
        $env:SqlServerDscCI = $script:previousCI
    }

    Context 'When running the <Scenario> fixture' -ForEach $mockScenarios {
        It 'Should stop unavailable media before setup and preserve ordinary test execution' {
            $mockFixturePath = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Path $mockFixturePath
            $mockResultPath = Join-Path $mockFixturePath 'result.json'
            (". '" + $script:mockHookPath.Replace("'", "''") + "'") |
                Set-Content -LiteralPath (Join-Path $mockFixturePath 'Pester.BeforeContainer.ps1') -Encoding UTF8

            foreach ($name in @('First', 'Second'))
            {
                $mockDiscovery = if ($Scenario -eq 'ResourceReportingFailure' -and $name -eq 'First')
                {
                    'BeforeDiscovery { ' + $script:mockResourceRequest + ' }'
                }
                else { '' }
                $mockFailure = if ($Scenario -eq 'IndependentFailure' -and $name -eq 'First')
                {
                    "throw 'Fixture unrelated failure'"
                }
                else { '' }
                @'
DISCOVERY
BeforeAll { 'setup' | Set-Content 'MARKERS/NAME-setup.txt' }
AfterAll { 'cleanup' | Set-Content 'MARKERS/NAME-cleanup.txt' }
Describe 'NAME' {
    It 'Should run with available media' {
        'body' | Set-Content 'MARKERS/NAME-body.txt'
        FAILURE
    }
}
'@.Replace('DISCOVERY', $mockDiscovery).Replace('FAILURE', $mockFailure).Replace('NAME', $name).
                    Replace('MARKERS', $mockFixturePath.Replace("'", "''")) |
                    Set-Content -LiteralPath (Join-Path $mockFixturePath "$name.Tests.ps1") -Encoding UTF8
            }

            if ($Scenario -eq 'IndependentDownload')
            {
                $mockCommandPath = Join-Path $mockFixturePath 'Commands'
                $mockIndependentPath = Join-Path $mockCommandPath 'Independent'
                $null = New-Item -ItemType Directory -Path $mockIndependentPath -Force
                # Keep the real inheritance boundary; replace only SQL module setup.
                "BeforeAll { 'bootstrap' | Set-Content '$mockFixturePath/command-bootstrap.txt' }" |
                    Set-Content -LiteralPath (Join-Path $mockCommandPath 'Pester.BeforeContainer.ps1')
                Copy-Item -LiteralPath $script:mockIndependentHookPath -Destination $mockIndependentPath
                @'
BeforeAll { 'setup' | Set-Content 'MARKERS/independent-setup.txt' }
AfterAll { 'cleanup' | Set-Content 'MARKERS/independent-cleanup.txt' }
Describe 'Independent download command' {
    It 'Should run without prerequisite media' {
        'body' | Set-Content 'MARKERS/independent-body.txt'
    }
}
'@.Replace('MARKERS', $mockFixturePath.Replace("'", "''")) |
                    Set-Content -LiteralPath (Join-Path $mockIndependentPath 'Independent.Tests.ps1') -Encoding UTF8
            }

            $mockOutput = & $script:mockPowerShellPath -NoProfile -NonInteractive -File $script:mockRunnerPath -PesterPath $script:mockPesterPath -HelperPath $script:mockHelperPath -FixturePath $mockFixturePath -ResultPath $mockResultPath -Scenario $Scenario -Category $Category 2>&1
            $LASTEXITCODE | Should-Be 0 -Because ($mockOutput -join [System.Environment]::NewLine)
            Test-Path -LiteralPath $mockResultPath | Should-BeTrue
            $mockResult = Get-Content -LiteralPath $mockResultPath -Raw | ConvertFrom-Json
            $mockResult.Passed | Should-Be $Passed
            $mockResult.Failed | Should-Be $Failed
            $mockResult.Containers | Should-Be $Containers
            $mockResult.Requests | Should-Be $Requests
            $mockResult.Result | Should-Be $(if ($Failed -eq 0 -and $Containers -eq 0) { 'Passed' } else { 'Failed' })
            foreach ($name in @('First', 'Second'))
            {
                $mockExpectedRuntime = $Runtime -or ($Scenario -eq 'ResourceReportingFailure' -and $name -eq 'Second')
                foreach ($phase in @('setup', 'body', 'cleanup'))
                {
                    $mockMarkerExists = Test-Path -LiteralPath (Join-Path $mockFixturePath "$name-$phase.txt")
                    if ($mockExpectedRuntime)
                    {
                        $mockMarkerExists | Should-BeTrue
                    }
                    else
                    {
                        $mockMarkerExists | Should-BeFalse
                    }
                }
            }
            if ($Scenario -eq 'IndependentDownload')
            {
                foreach ($phase in @('setup', 'body', 'cleanup'))
                {
                    Test-Path -LiteralPath (Join-Path $mockFixturePath "independent-$phase.txt") | Should-BeTrue
                }
                Test-Path -LiteralPath (Join-Path $mockFixturePath 'command-bootstrap.txt') | Should-BeTrue
            }
            if ($Scenario -in @('SqlFailure', 'IndependentDownload', 'ReportingFailure', 'ResourceReportingFailure'))
            {
                $mockResult.Delays | Should-BeCollection -Count 2
                $mockResult.Delays[0] | Should-Be 5
                $mockResult.Delays[1] | Should-Be 10
            }
            else
            {
                $mockResult.Delays | Should-BeCollection -Count 0
            }
            @(Get-ChildItem -LiteralPath $mockFixturePath -Filter '*.partial').Count | Should-Be 0
        }
    }
}
