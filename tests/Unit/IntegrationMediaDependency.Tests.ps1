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
            @{ Scenario = 'CustomSsrsMissing'; Category = 'Integration_SQL2019_RS'; Passed = 2; Failed = 0; Containers = 0; Requests = 2; Runtime = $true }
            @{ Scenario = 'CustomSsrsExisting'; Category = 'Integration_SQL2019_RS'; Passed = 2; Failed = 0; Containers = 0; Requests = 1; Runtime = $true }
            @{ Scenario = 'CustomPbirsMissing'; Category = 'Integration_PowerBI'; Passed = 2; Failed = 0; Containers = 0; Requests = 2; Runtime = $true }
            @{ Scenario = 'CustomPbirsExisting'; Category = 'Integration_PowerBI'; Passed = 2; Failed = 0; Containers = 0; Requests = 1; Runtime = $true }
            @{ Scenario = 'CustomResourceMissing'; Category = 'Integration_SQL2019'; Passed = 2; Failed = 0; Containers = 0; Requests = 2; Runtime = $true }
            @{ Scenario = 'CustomResourceExisting'; Category = 'Integration_SQL2019'; Passed = 2; Failed = 0; Containers = 0; Requests = 1; Runtime = $true }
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
            $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and
            $node.Left.VariablePath.UserPath -eq 'env:ReportingServicesMediaPath'
        }, $true).Extent.Text
        if (-not $script:mockResourceRequest) { throw 'Missing Reporting Services discovery acquisition.' }

        # Exercise only media-path expressions, never installer or service operations.
        $mockConsumerFiles = @(
            'Prerequisites'
            'Get-SqlDscRSPackage'
            'Install-SqlDscReportingService'
            'Install-SqlDscPowerBIReportServer'
            'Repair-SqlDscReportingService'
            'Repair-SqlDscPowerBIReportServer'
            'Uninstall-SqlDscReportingService'
            'Uninstall-SqlDscPowerBIReportServer'
        )
        $script:mockConsumerReads = foreach ($mockConsumerFile in $mockConsumerFiles)
        {
            $mockConsumerAst = [System.Management.Automation.Language.Parser]::ParseFile(
                "$PSScriptRoot/../Integration/Commands/$mockConsumerFile.Integration.Tests.ps1",
                [ref] $tokens, [ref] $parseErrors)
            $mockConsumerAst.FindAll({
                param ($node)
                $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and
                $node.Left.VariablePath.UserPath -in @('mediaFile', 'reportingServicesExecutable',
                    'powerBIReportServerExecutable', 'script:reportingServicesExecutable',
                    'script:powerBIReportServerExecutable')
            }, $true) | ForEach-Object { $_.Right.Extent.Text }
        }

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
            $mockScenarioHookPath = $script:mockHookPath
            $mockScenarioHelperPath = $script:mockHelperPath
            $mockConsumerChecks = ''
            if ($Scenario -like 'Custom*')
            {
                # Copy the real helper/hook so its relative JSON lookup stays in TestDrive.
                $mockHelperDirectory = Join-Path $mockFixturePath 'TestHelpers'
                $mockIntegrationDirectory = Join-Path $mockFixturePath 'Integration'
                $mockResourceDirectory = Join-Path $mockIntegrationDirectory 'Resources'
                $null = New-Item -ItemType Directory -Path $mockHelperDirectory, $mockResourceDirectory
                Copy-Item -LiteralPath $script:mockHelperPath -Destination $mockHelperDirectory
                Copy-Item -LiteralPath (Join-Path (Split-Path $script:mockHelperPath) 'en-US') -Destination $mockHelperDirectory -Recurse
                Copy-Item -LiteralPath $script:mockHookPath -Destination $mockIntegrationDirectory
                $mockScenarioHelperPath = Join-Path $mockHelperDirectory 'IntegrationMediaDownload.psm1'
                $mockScenarioHookPath = Join-Path $mockIntegrationDirectory 'Pester.BeforeContainer.ps1'
                $mockCustomPath = Join-Path $mockFixturePath 'configured-installer.exe'
                @{ AllNodes = @(@{ NodeName = 'localhost'; MediaPath = $mockCustomPath }) } | ConvertTo-Json |
                    Set-Content -LiteralPath (Join-Path $mockResourceDirectory 'DSC_SqlRSSetup.config.json') -Encoding UTF8
                if ($Scenario -like '*Existing')
                {
                    [System.IO.File]::WriteAllText($mockCustomPath, 'complete')
                }
                foreach ($mockConsumerRead in $script:mockConsumerReads)
                {
                    $mockConsumerChecks += @'
        $script:temporaryFolder = $env:TEMP
        $fileName = if ($env:TEST_CONFIGURATION -eq 'Integration_PowerBI') { 'PowerBIReportServer.exe' } else { 'SQLServerReportingServices.exe' }
        $mockConsumer = READ
        $mockConsumerPath = if ($mockConsumer -is [System.IO.FileInfo]) { $mockConsumer.FullName } else { [string] $mockConsumer }
        $mockConsumerFile = Get-Item -LiteralPath $mockConsumerPath -ErrorAction Stop
        $mockExpectedFile = [System.IO.FileInfo]::new((Join-Path $env:TEMP 'configured-installer.exe'))
        $mockConsumerFile.FullName | Should-Be $mockExpectedFile.FullName
        Get-Content -LiteralPath $mockConsumerFile.FullName -Raw | Should-Be 'complete'

'@.Replace('READ', $mockConsumerRead)
                }
            }
            (". '" + $mockScenarioHookPath.Replace("'", "''") + "'") |
                Set-Content -LiteralPath (Join-Path $mockFixturePath 'Pester.BeforeContainer.ps1') -Encoding UTF8

            foreach ($name in @('First', 'Second'))
            {
                $mockDiscovery = if (($Scenario -eq 'ResourceReportingFailure' -or $Scenario -like 'CustomResource*') -and $name -eq 'First')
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
CONSUMERS
    }
}
'@.Replace('DISCOVERY', $mockDiscovery).Replace('FAILURE', $mockFailure).Replace('CONSUMERS', $mockConsumerChecks).Replace('NAME', $name).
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

            $mockOutput = & $script:mockPowerShellPath -NoProfile -NonInteractive -File $script:mockRunnerPath -PesterPath $script:mockPesterPath -HelperPath $mockScenarioHelperPath -FixturePath $mockFixturePath -ResultPath $mockResultPath -Scenario $Scenario -Category $Category 2>&1
            $LASTEXITCODE | Should-Be 0 -Because ($mockOutput -join [System.Environment]::NewLine)
            Test-Path -LiteralPath $mockResultPath | Should-BeTrue
            $mockResult = Get-Content -LiteralPath $mockResultPath -Raw | ConvertFrom-Json
            $mockResult.Passed | Should-Be $Passed
            $mockResult.Failed | Should-Be $Failed
            $mockResult.Containers | Should-Be $Containers
            $mockResult.Requests | Should-Be $Requests
            if ($Scenario -like 'Custom*')
            {
                $script:mockConsumerReads.Count | Should-Be 10
                Test-Path -LiteralPath (Join-Path $mockFixturePath 'SQLServerReportingServices.exe') | Should-BeFalse
                Test-Path -LiteralPath (Join-Path $mockFixturePath 'PowerBIReportServer.exe') | Should-BeFalse
            }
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
