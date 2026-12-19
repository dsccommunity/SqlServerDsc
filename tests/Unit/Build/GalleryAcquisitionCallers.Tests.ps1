[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }

    Import-Module -Name 'powershell-yaml' -ErrorAction 'Stop'
    $script:mockCallerCases = @()
    $mockTokens = $null
    $mockParseErrors = $null
    $mockPrerequisitePath = Join-Path $PSScriptRoot '../../TestHelpers/CommonTestHelper.psm1'
    $mockAst = [System.Management.Automation.Language.Parser]::ParseFile(
        $mockPrerequisitePath, [ref] $mockTokens, [ref] $mockParseErrors
    )
    $mockInstallFunction = $mockAst.Find({
        param ($Node)
        $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $Node.Name -eq 'Install-SqlServerModuleForCI'
    }, $true)
    $mockInstallCode = ($mockInstallFunction.Body.EndBlock.Statements.Extent.Text) -join [System.Environment]::NewLine
    $mockVersions = @('21.1.18256', '22.2.0', '22.4.5.1')
    foreach ($mockVersion in $mockVersions)
    {
        $script:mockCallerCases += @{
            MockLabel = "Install-SqlServerModuleForCI $mockVersion"
            MockCode = '$Version = [System.Version] ''{0}''; $PSScriptRoot = ''{1}''; {2}' -f $mockVersion,
                (Split-Path -Path $mockPrerequisitePath -Parent), $mockInstallCode
            MockName = 'SqlServer'
            MockVersion = $mockVersion
            MockScope = 'AllUsers'
            MockPassThru = $false
            MockQuiet = $false
            MockVerbose = $false
            MockVersionReads = 0
            MockDscCalls = 0
        }
    }

    $mockPipeline = Get-Content (Join-Path $PSScriptRoot '../../../azure-pipelines.yml') -Raw | ConvertFrom-Yaml
    foreach ($mockStage in $mockPipeline.stages)
    {
        foreach ($mockJob in $mockStage.jobs)
        {
            foreach ($mockStep in $mockJob.steps)
            {
                if ($mockStep.pwsh -match '\bInvoke-PSResourceAcquisition\b')
                {
                    $mockIsSqlServer = $mockStep.pwsh -notmatch '\bInstall-DscExe\b'
                    $script:mockCallerCases += @{
                        MockLabel = '{0}: {1}' -f $mockStage.stage, $mockStep.displayName
                        MockCode = $mockStep.pwsh
                        MockName = if ($mockIsSqlServer) { 'SqlServer' } else { 'PSDSC' }
                        MockVersion = ''
                        MockScope = if ($mockIsSqlServer) { 'CurrentUser' } else { '' }
                        MockPassThru = $false
                        MockQuiet = -not $mockIsSqlServer
                        MockVerbose = $mockIsSqlServer
                        MockVersionReads = if ($mockIsSqlServer) { 1 } else { 0 }
                        MockDscCalls = if ($mockIsSqlServer) { 0 } else { 1 }
                    }
                }
            }
        }
    }
    $script:mockCallerCount = @(@{ MockCount = $script:mockCallerCases.Count })
}

BeforeAll {
    $script:mockHadCiVariable = Test-Path Env:SqlServerDscCI
    $script:mockOriginalCiValue = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true
    $script:moduleName = 'GalleryCallerTests'
    $mockHelperPath = Join-Path $PSScriptRoot '../../../.build/Invoke-PSResourceAcquisition.ps1'
    $mockModule = New-Module -Name $script:moduleName -ArgumentList $mockHelperPath -ScriptBlock {
        param ($MockHelperPath)

        function Install-PSResource
        {
            [CmdletBinding()]
            param ($Name, $Version, $Repository, $Scope, [switch] $TrustRepository,
                [switch] $Quiet, [switch] $Confirm, [switch] $PassThru)
        }

        function Install-DscExe { param ([switch] $IncludePrerelease, [switch] $Force, [switch] $Verbose) }
        function Remove-PowerShellModuleFromCI { param ($Name) }
        function Import-Module { param ($Name) }
        function Remove-Module { param ($Name) }
        function Get-Module { param ($Name, $FullyQualifiedName, [switch] $ListAvailable) }

        . $MockHelperPath
        Export-ModuleMember -Function Invoke-PSResourceAcquisition
    }
    $mockModule | Import-Module -Force -ErrorAction 'Stop'
    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    if ($script:mockHadCiVariable) { $env:SqlServerDscCI = $script:mockOriginalCiValue }
    else { Remove-Item Env:SqlServerDscCI -ErrorAction 'SilentlyContinue' }
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    Remove-Module -Name $script:moduleName -Force -ErrorAction 'SilentlyContinue'
}

Describe 'GalleryAcquisitionCallers' {
    BeforeEach {
        $script:mockState = [PSCustomObject] @{
            Attempts = 0
            Delays = @()
            Completed = 0
            VersionReads = 0
            DscCalls = 0
            Status = [System.Net.HttpStatusCode]::BadGateway
            Expected = $null
        }
        InModuleScope -Parameters @{ MockState = $script:mockState } -ScriptBlock { $script:mockState = $MockState }
        Mock -CommandName Install-PSResource -MockWith {
            $script:mockState.Attempts++
            if ($script:mockState.Attempts -eq 1 -or $script:mockState.Status -eq [System.Net.HttpStatusCode]::Unauthorized)
            {
                $mockError = [System.Exception]::new('Injected Gallery failure.')
                $mockError | Add-Member -NotePropertyName StatusCode -NotePropertyValue $script:mockState.Status
                throw $mockError
            }

            if ($PassThru) { $script:mockResource }
        }
        Mock -CommandName Start-Sleep -MockWith { $script:mockState.Delays += $Seconds }
        Mock -CommandName Write-Warning
        Mock -CommandName Install-DscExe -MockWith { $script:mockState.DscCalls++ }
        Mock -CommandName Get-Module -MockWith {
            if (-not $FullyQualifiedName -or $script:mockState.Attempts -gt 1)
            {
                $script:mockResource
            }
        }
    }

    It 'Should discover all six required installation callers' -ForEach $script:mockCallerCount {
        $MockCount | Should-Be 6
    }

    Context 'When executing <MockLabel>' -ForEach $script:mockCallerCases {
        BeforeEach {
            $script:mockState.Expected = @{
                Name = $MockName; Version = $MockVersion; Scope = $MockScope
                PassThru = $MockPassThru; Quiet = $MockQuiet; Verbose = $MockVerbose
            }
            $script:mockResource = [PSCustomObject] @{
                Name = $MockName
                Path = 'C:\StubModules'
                PrivateData = @{ PSData = @{ Prerelease = '' } }
            }
            $script:mockResource | Add-Member -MemberType ScriptProperty -Name Version -Value {
                $script:mockState.VersionReads++
                $script:mockState.Expected.Version
            }
            InModuleScope -Parameters @{ MockResource = $script:mockResource } -ScriptBlock {
                $script:mockResource = $MockResource
            }
        }

        It 'Should recover one transient failure and continue once with unchanged inputs' {
            InModuleScope -Parameters @{
                MockCode = $MockCode; MockVersionReads = $MockVersionReads; MockDscCalls = $MockDscCalls
            } -ScriptBlock {
                $mockCaller = $ExecutionContext.SessionState.Module.NewBoundScriptBlock(
                    [ScriptBlock]::Create($MockCode + '; $script:mockState.Completed++')
                )
                Set-StrictMode -Version 1.0
                $null = & $mockCaller

                $script:mockState.Attempts | Should-Be 2
                $script:mockState.Delays | Should-BeCollection -Count 1
                $script:mockState.Delays[0] | Should-Be 5
                $script:mockState.Completed | Should-Be 1
                $script:mockState.VersionReads | Should-Be $MockVersionReads
                $script:mockState.DscCalls | Should-Be $MockDscCalls
                Should-Invoke -CommandName Install-PSResource -Exactly -Times 2 -Scope It -ParameterFilter {
                    $Name -eq $script:mockState.Expected.Name -and
                    [System.String] $Version -eq $script:mockState.Expected.Version -and
                    [System.String] $Scope -eq $script:mockState.Expected.Scope -and
                    [System.Boolean] $PassThru -eq $script:mockState.Expected.PassThru -and
                    [System.Boolean] $Quiet -eq $script:mockState.Expected.Quiet -and
                    [System.Boolean] $Verbose -eq $script:mockState.Expected.Verbose -and
                    $Repository -eq 'PSGallery' -and $TrustRepository -and -not $Confirm -and $ErrorAction -eq 'Stop'
                }
            }
        }

        It 'Should propagate a permanent failure without running subsequent work' {
            InModuleScope -Parameters @{ MockCode = $MockCode } -ScriptBlock {
                $script:mockState.Status = [System.Net.HttpStatusCode]::Unauthorized
                $mockCaller = $ExecutionContext.SessionState.Module.NewBoundScriptBlock(
                    [ScriptBlock]::Create($MockCode + '; $script:mockState.Completed++')
                )
                Set-StrictMode -Version 1.0
                { & $mockCaller } | Should-Throw

                $script:mockState.Attempts | Should-Be 1
                $script:mockState.Completed | Should-Be 0
                $script:mockState.VersionReads | Should-Be 0
                $script:mockState.DscCalls | Should-Be 0
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            }
        }
    }
}
