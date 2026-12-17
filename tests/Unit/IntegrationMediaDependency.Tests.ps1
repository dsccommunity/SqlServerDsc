[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name DscResource.Test))
        {
            if (-not (Get-Module -Name DscResource.Test -ListAvailable))
            {
                & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            Import-Module -Name DscResource.Test -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

Describe 'Integration media dependency execution' {
    BeforeDiscovery {
        $mockScenarios = @(
            @{ Scenario = 'SqlFailure'; Passed = 2; Failed = 1; Skipped = 3; Requests = 3; SqlSetup = $false; ReportingSetup = $true; BothSetup = $false }
            @{ Scenario = 'ReportingFailure'; Passed = 3; Failed = 1; Skipped = 2; Requests = 3; SqlSetup = $true; ReportingSetup = $false; BothSetup = $false }
            @{ Scenario = 'IndependentFailure'; Passed = 5; Failed = 1; Skipped = 0; Requests = 1; SqlSetup = $true; ReportingSetup = $true; BothSetup = $true }
            @{ Scenario = 'Success'; Passed = 6; Failed = 0; Skipped = 0; Requests = 1; SqlSetup = $true; ReportingSetup = $true; BothSetup = $true }
        )
    }

    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        $script:mockPowerShellPath = (Get-Process -Id $PID).Path
        $script:mockPesterPath = (Get-Module -Name Pester).Path
        $script:mockHelperPath = (Resolve-Path "$PSScriptRoot/../TestHelpers/IntegrationMediaDownload.psm1").Path
        $script:mockGuards = @{}

        foreach ($media in @('SqlServer', 'ReportingServices', 'Both', 'Mount'))
        {
            $relativePath = switch ($media)
            {
                'SqlServer' { '../Integration/Commands/Install-SqlDscServer.Integration.Tests.ps1' }
                'ReportingServices' { '../Integration/Commands/Install-SqlDscReportingService.Integration.Tests.ps1' }
                'Both' { '../Integration/Resources/DSC_SqlRS_Default.Integration.Tests.ps1' }
                'Mount' { '../Integration/Commands/Prerequisites.Integration.Tests.ps1' }
            }
            $tokens = $null
            $parseErrors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile(
                (Join-Path $PSScriptRoot $relativePath), [ref] $tokens, [ref] $parseErrors)

            if ($media -eq 'Mount')
            {
                $script:mockGuards[$media] = $ast.Find({
                    param ($node)
                    $node -is [System.Management.Automation.Language.CommandAst] -and
                    $node.GetCommandName() -eq 'BeforeEach'
                }, $true).Extent.Text
            }
            else
            {
                $describe = $ast.Find({
                    param ($node)
                    $node -is [System.Management.Automation.Language.CommandAst] -and
                    $node.GetCommandName() -eq 'Describe'
                }, $true)
                $skipParameter = $describe.CommandElements | Where-Object {
                    $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq 'Skip'
                }
                $script:mockGuards[$media] = $skipParameter.Argument.Extent.Text
            }

            if (-not $script:mockGuards[$media])
            {
                throw "Missing integration media guard for $media."
            }
        }

        $script:mockRunnerPath = Join-Path $TestDrive 'Invoke-Fixture.ps1'
        @'
param ($PesterPath, $FixturePath, $ResultPath)
function Invoke-Fixture
{
    $ErrorActionPreference = 'Stop'
    Import-Module -Name $PesterPath -ErrorAction Stop
    $configuration = New-PesterConfiguration
    $configuration.Run.Path = $FixturePath
    $configuration.Run.PassThru = $true
    $configuration.Run.Exit = $false
    $configuration.Run.Throw = $false
    $configuration.Should.DisableV5 = $true
    $configuration.TestRegistry.Enabled = $false
    $configuration.Output.Verbosity = 'None'
    $configuration.Output.CIFormat = 'None'
    $result = Invoke-Pester -Configuration $configuration
    $result | Select-Object PassedCount, FailedCount, SkippedCount, FailedContainersCount |
        ConvertTo-Json | Set-Content -LiteralPath $ResultPath -Encoding UTF8
}
Invoke-Fixture
exit 0
'@ | Set-Content -LiteralPath $script:mockRunnerPath -Encoding UTF8
    }

    AfterAll {
        $env:SqlServerDscCI = $script:previousCI
    }

    Context 'When running the <Scenario> fixture' -ForEach $mockScenarios {
        It 'Should preserve failure and run only work with available media' {
            $mockFixturePath = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Path $mockFixturePath
            $mockResultPath = Join-Path $mockFixturePath 'result.json'
            $mockFailures = if ($Scenario -in @('SqlFailure', 'ReportingFailure')) { 3 } else { 0 }
            $mockExtension = if ($Scenario -eq 'ReportingFailure') { '.exe' } else { '.iso' }
            $mockBootstrap = @'
BeforeDiscovery { Import-Module -Name 'HELPER' -Force -ErrorAction Stop }
Describe 'Acquisition' {
    BeforeAll {
        $PSDefaultParameterValues['Mock:ModuleName'] = 'IntegrationMediaDownload'
        $script:mockFixtureState = InModuleScope -ModuleName IntegrationMediaDownload -ScriptBlock {
            $script:mockFixtureState = @{ Failures = FAILURES; Requests = 0; Delays = @() }
            $script:mockFixtureState
        }
        Mock Open-SqlIntegrationMediaResponse {
            $script:mockFixtureState.Requests++
            if ($script:mockFixtureState.Failures -gt 0)
            {
                $script:mockFixtureState.Failures--
                throw [System.Net.WebException]::new('Fixture receive failure', $null, [System.Net.WebExceptionStatus]::ReceiveFailure, $null)
            }
            $response = [pscustomobject] @{ ContentLength = 8 }
            $response | Add-Member -MemberType ScriptMethod -Name GetResponseStream -Value {
                [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('complete'))
            }
            $response | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $null = 1 }
            return $response
        }
        Mock Start-Sleep { $script:mockFixtureState.Delays += $Seconds }
    }
    It 'Should acquire prerequisites' {
        $null = Save-SqlIntegrationMediaFile -Uri 'https://example.test/media' -DestinationPath 'DESTINATION'
        INDEPENDENT_FAILURE
    }
    Context 'Mount' {
        MOUNT_GUARD
        It 'Should execute mounting' { 'mount' | Set-Content 'MARKERS/mount.txt' }
    }
    AfterAll {
        $script:mockFixtureState | ConvertTo-Json | Set-Content 'MARKERS/requests.json'
        'cleanup' | Set-Content 'MARKERS/cleanup.txt'
        $PSDefaultParameterValues.Remove('Mock:ModuleName')
    }
}
'@
            $mockIndependentFailure = if ($Scenario -eq 'IndependentFailure') { "throw 'Fixture unrelated failure'" } else { '' }
            $mockBootstrap.Replace('HELPER', $script:mockHelperPath.Replace("'", "''")).
                Replace('FAILURES', [string] $mockFailures).
                Replace('DESTINATION', (Join-Path $mockFixturePath "media$mockExtension").Replace("'", "''")).
                Replace('INDEPENDENT_FAILURE', $mockIndependentFailure).
                Replace('MOUNT_GUARD', $script:mockGuards.Mount).
                Replace('MARKERS', $mockFixturePath.Replace("'", "''")) |
                Set-Content -LiteralPath (Join-Path $mockFixturePath '01-Acquisition.Tests.ps1') -Encoding UTF8

            foreach ($media in @('SqlServer', 'ReportingServices', 'Both'))
            {
                @'
BeforeAll { 'setup' | Set-Content 'MARKERS/MEDIA-setup.txt' }
Describe 'MEDIA' -Skip:GUARD {
    It 'Should execute dependent work' { 'body' | Set-Content 'MARKERS/MEDIA-body.txt' }
}
'@.Replace('GUARD', $script:mockGuards[$media]).Replace('MEDIA', $media).
                    Replace('MARKERS', $mockFixturePath.Replace("'", "''")) |
                    Set-Content -LiteralPath (Join-Path $mockFixturePath "02-$media.Tests.ps1") -Encoding UTF8
            }
            @'
Describe 'Independent' {
    It 'Should continue independent work' { 'independent' | Set-Content 'MARKERS/independent.txt' }
}
'@.Replace('MARKERS', $mockFixturePath.Replace("'", "''")) |
                Set-Content -LiteralPath (Join-Path $mockFixturePath '03-Independent.Tests.ps1') -Encoding UTF8

            # Isolate intentional fixture failures from this unit run and its reports.
            $mockOutput = & $script:mockPowerShellPath -NoProfile -NonInteractive -File $script:mockRunnerPath -PesterPath $script:mockPesterPath -FixturePath $mockFixturePath -ResultPath $mockResultPath 2>&1
            $LASTEXITCODE | Should-Be 0 -Because ($mockOutput -join [System.Environment]::NewLine)
            Test-Path -LiteralPath $mockResultPath | Should-BeTrue
            $mockResult = Get-Content -LiteralPath $mockResultPath -Raw | ConvertFrom-Json
            $mockResult.PassedCount | Should-Be $Passed
            $mockResult.FailedCount | Should-Be $Failed
            $mockResult.SkippedCount | Should-Be $Skipped
            $mockResult.FailedContainersCount | Should-Be 0

            foreach ($media in @('SqlServer', 'ReportingServices', 'Both'))
            {
                $mockExpected = switch ($media) { 'SqlServer' { $SqlSetup }; 'ReportingServices' { $ReportingSetup }; 'Both' { $BothSetup } }
                Test-Path -LiteralPath (Join-Path $mockFixturePath "$media-setup.txt") | Should-Be $mockExpected
                Test-Path -LiteralPath (Join-Path $mockFixturePath "$media-body.txt") | Should-Be $mockExpected
            }
            Test-Path -LiteralPath (Join-Path $mockFixturePath 'mount.txt') | Should-Be $SqlSetup
            Test-Path -LiteralPath (Join-Path $mockFixturePath 'cleanup.txt') | Should-BeTrue
            Test-Path -LiteralPath (Join-Path $mockFixturePath 'independent.txt') | Should-BeTrue
            $mockTransfers = Get-Content -LiteralPath (Join-Path $mockFixturePath 'requests.json') -Raw | ConvertFrom-Json
            $mockTransfers.Requests | Should-Be $Requests
            if ($mockFailures -gt 0)
            {
                $mockTransfers.Delays | Should-BeCollection -Count 2
                $mockTransfers.Delays[0] | Should-Be 5
                $mockTransfers.Delays[1] | Should-Be 10
            }
            else
            {
                $mockTransfers.Delays | Should-BeCollection -Count 0
            }
        }
    }
}
