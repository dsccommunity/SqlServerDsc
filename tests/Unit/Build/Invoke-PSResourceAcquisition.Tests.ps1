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

    $script:mockOperations = @(
        @{ MockOperation = 'Save'; MockCommand = 'Save-PSResource' }
        @{ MockOperation = 'Install'; MockCommand = 'Install-PSResource' }
    )
    $script:mockTransientStatuses = @(408, 429, 500, 502, 503, 504) | ForEach-Object { @{ MockStatus = $_ } }
    $script:mockPermanentStatuses = @(400, 401, 403, 404) | ForEach-Object { @{ MockStatus = $_ } }
    $script:mockRetryHeaders = @(
        @{ MockHeader = '20'; MockDelay = 20; MockAttempts = 2 }
        @{ MockHeader = '2'; MockDelay = 5; MockAttempts = 2 }
        @{ MockHeader = 'Fri, 11 Dec 2026 12:00:20 GMT'; MockDelay = 20; MockAttempts = 2 }
        @{ MockHeader = 'Fri, 11 Dec 2026 11:59:00 GMT'; MockDelay = 5; MockAttempts = 2 }
        @{ MockHeader = 'invalid'; MockDelay = 5; MockAttempts = 2 }
        @{ MockHeader = '61'; MockDelay = 0; MockAttempts = 1 }
    )
    $script:mockSavePaths = @(
        @{ MockParameterName = 'savePowerShellGetParameters' }
        @{ MockParameterName = 'savePSResourceParameters' }
    )
}

BeforeAll {
    $script:mockHadCiVariable = Test-Path -Path Env:SqlServerDscCI
    $script:mockOriginalCiValue = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true
    $script:moduleName = 'GalleryAcquisitionTests'
    $mockHelperPath = Join-Path $PSScriptRoot '../../../.build/Invoke-PSResourceAcquisition.ps1'
    $mockResolverPath = Join-Path $PSScriptRoot '../../../Resolve-Dependency.ps1'
    $mockModule = New-Module -Name $script:moduleName -ArgumentList $mockHelperPath, $mockResolverPath -ScriptBlock {
        param ($MockHelperPath, $MockResolverPath)

        # Acquisition stubs let the bootstrap helper run without restoring a package manager.
        function Save-PSResource
        {
            [CmdletBinding()]
            param ($Name, $Version, $Repository, $Path, $Scope, [switch] $TrustRepository,
                [switch] $PassThru, [switch] $Prerelease, [switch] $Confirm)
        }

        function Install-PSResource
        {
            [CmdletBinding()]
            param ($Name, $Version, $Repository, $Path, $Scope, [switch] $TrustRepository,
                [switch] $PassThru, [switch] $Prerelease, [switch] $Confirm)
        }

        $script:mockResolverPath = $MockResolverPath
        if (Test-Path -LiteralPath $MockHelperPath)
        {
            . $MockHelperPath
        }
    }
    $mockModule | Import-Module -Force -ErrorAction 'Stop'

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    if ($script:mockHadCiVariable)
    {
        $env:SqlServerDscCI = $script:mockOriginalCiValue
    }
    else
    {
        Remove-Item -Path Env:SqlServerDscCI -ErrorAction 'SilentlyContinue'
    }

    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    Remove-Module -Name $script:moduleName -Force -ErrorAction 'SilentlyContinue'
}

Describe 'Invoke-PSResourceAcquisition' {
    BeforeEach {
        $script:mockState = [PSCustomObject] @{
            Attempts = 0
            Delays = @()
            Warnings = @()
            Failures = @()
            PartialOutput = $false
            Resource = [PSCustomObject] @{ Name = 'SqlServer'; Version = '22.2.0' }
            HttpError = [System.InvalidOperationException]::new('Gallery request failed.')
            Parameters = @{
                Name = 'SqlServer'
                Version = '22.2.0'
                Repository = 'PSGallery'
                TrustRepository = $true
                PassThru = $true
                Confirm = $false
            }
        }
        $script:mockState.HttpError | Add-Member -NotePropertyName StatusCode -NotePropertyValue ([System.Net.HttpStatusCode]::BadGateway)
        InModuleScope -Parameters @{ MockState = $script:mockState } -ScriptBlock {
            $script:mockState = $MockState
        }
        Mock -CommandName Save-PSResource -MockWith {
            $script:mockState.Attempts++
            if ($script:mockState.Attempts -le $script:mockState.Failures.Count)
            {
                if ($script:mockState.PartialOutput) { 'Incomplete acquisition output' }
                throw $script:mockState.Failures[$script:mockState.Attempts - 1]
            }
            $script:mockState.Resource
        }
        Mock -CommandName Install-PSResource -MockWith {
            $script:mockState.Attempts++
            if ($script:mockState.Attempts -le $script:mockState.Failures.Count)
            {
                if ($script:mockState.PartialOutput) { 'Incomplete acquisition output' }
                throw $script:mockState.Failures[$script:mockState.Attempts - 1]
            }
            $script:mockState.Resource
        }
        Mock -CommandName Start-Sleep -MockWith { $script:mockState.Delays += $Seconds }
        Mock -CommandName Get-Date -MockWith { [System.DateTime]::new(2026, 12, 11, 12, 0, 0, [System.DateTimeKind]::Utc) }
        Mock -CommandName Write-Warning -MockWith { $script:mockState.Warnings += $Message }
    }

    Context 'When acquiring a resource with <MockOperation>' -ForEach $script:mockOperations {
        It 'Should return the immediate result without sleeping' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation; MockCommand = $MockCommand } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                Should-Invoke -CommandName $MockCommand -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Name -eq 'SqlServer' -and $Version -eq '22.2.0' -and $Repository -eq 'PSGallery' -and
                    $TrustRepository -and $PassThru -and -not $Confirm -and $ErrorAction -eq 'Stop'
                }
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
                $script:mockState.Parameters.ContainsKey('ErrorAction') | Should-BeFalse
            }
        }

        It 'Should recover from HTTP <MockStatus> on the next attempt' -ForEach $script:mockTransientStatuses {
            InModuleScope -Parameters @{ MockOperation = $MockOperation; MockStatus = $MockStatus } -ScriptBlock {
                $script:mockState.HttpError.StatusCode = [System.Enum]::ToObject([System.Net.HttpStatusCode], $MockStatus)
                $script:mockState.Failures = @($script:mockState.HttpError)
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                $script:mockState.Attempts | Should-Be 2
                $script:mockState.Delays | Should-BeCollection -Count 1
                $script:mockState.Delays[0] | Should-Be 5
            }
        }

        It 'Should forward the destination and prerelease setting unchanged' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation; MockCommand = $MockCommand } -ScriptBlock {
                $script:mockState.Parameters.Prerelease = $true
                if ($MockOperation -eq 'Save')
                {
                    $script:mockState.Parameters.Path = 'C:\DependencyCache'
                }
                else
                {
                    $script:mockState.Parameters.Scope = 'AllUsers'
                }
                Set-StrictMode -Version 1.0
                $null = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                Should-Invoke -CommandName $MockCommand -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Prerelease -and ($Path -eq 'C:\DependencyCache' -or $Scope -eq 'AllUsers')
                }
            }
        }

        It 'Should stop after three failed attempts and preserve the final error' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $mockFinalError = [System.Management.Automation.ErrorRecord]::new(
                    $script:mockState.HttpError, 'GalleryFinalFailure', [System.Management.Automation.ErrorCategory]::ConnectionError, 'SqlServer'
                )
                $script:mockState.Failures = @($script:mockState.HttpError, $script:mockState.HttpError, $mockFinalError)
                $mockCaught = $null
                Set-StrictMode -Version 1.0
                try { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters }
                catch { $mockCaught = $_ }

                $script:mockState.Attempts | Should-Be 3
                $script:mockState.Delays | Should-BeCollection -Count 2
                $script:mockState.Delays[0] | Should-Be 5
                $script:mockState.Delays[1] | Should-Be 10
                $mockCaught.FullyQualifiedErrorId | Should-BeLikeString 'GalleryFinalFailure*'
                $mockCaught.TargetObject | Should-Be 'SqlServer'
            }
        }

        It 'Should propagate HTTP <MockStatus> without retrying' -ForEach $script:mockPermanentStatuses {
            InModuleScope -Parameters @{ MockOperation = $MockOperation; MockStatus = $MockStatus } -ScriptBlock {
                $script:mockState.HttpError.StatusCode = [System.Net.HttpStatusCode] $MockStatus
                $script:mockState.Failures = @($script:mockState.HttpError)
                Set-StrictMode -Version 1.0
                { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters } | Should-Throw

                $script:mockState.Attempts | Should-Be 1
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            }
        }

        It 'Should propagate a status-less error without interpreting URL digits' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Failures = @([System.InvalidOperationException]::new('Request failed at https://example.invalid/packages/502'))
                Set-StrictMode -Version 1.0
                { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters } | Should-Throw

                $script:mockState.Attempts | Should-Be 1
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            }
        }

        It 'Should recognize a wrapped PSResourceGet HTTP status message' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $mockInnerError = [System.InvalidOperationException]::new('Response status code does not indicate success: 502 (Bad Gateway).')
                $script:mockState.Failures = @([System.Exception]::new('Wrapped package acquisition failure.', $mockInnerError))
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                $script:mockState.Attempts | Should-Be 2
            }
        }

        It 'Should propagate a filesystem failure without retrying' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Failures = @([System.IO.IOException]::new('Destination is unavailable.'))
                Set-StrictMode -Version 1.0
                { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters } | Should-Throw

                $script:mockState.Attempts | Should-Be 1
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            }
        }

        It 'Should prefer a nested typed status over conflicting outer message text' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.HttpError.StatusCode = [System.Net.HttpStatusCode]::Unauthorized
                $script:mockState.Failures = @([System.Exception]::new('Response status code does not indicate success: 502 (Bad Gateway).', $script:mockState.HttpError))
                Set-StrictMode -Version 1.0
                { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters } | Should-Throw

                $script:mockState.Attempts | Should-Be 1
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
            }
        }

        It 'Should use a status from a wrapped HTTP response' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $mockResponseError = [System.Exception]::new('Request failed.')
                $mockResponseError | Add-Member -NotePropertyName Response -NotePropertyValue ([PSCustomObject] @{
                    StatusCode = [System.Net.HttpStatusCode]::ServiceUnavailable
                })
                $script:mockState.Failures = @([System.Exception]::new('Wrapped response.', $mockResponseError))
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                $script:mockState.Attempts | Should-Be 2
            }
        }

        It 'Should discard output from failed attempts' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Failures = @($script:mockState.HttpError)
                $script:mockState.PartialOutput = $true
                Set-StrictMode -Version 1.0
                $mockResults = @(Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters)

                $mockResults | Should-BeCollection -Count 1
                [System.Object]::ReferenceEquals($mockResults[0], $script:mockState.Resource) | Should-BeTrue
            }
        }

        It 'Should keep a recovered error out of the caller error variable' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Failures = @($script:mockState.HttpError)
                $mockErrors = @()
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters -ErrorVariable mockErrors

                [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                $mockErrors.Count | Should-Be 0
            }
        }

        It 'Should identify the retry without logging the repository URL' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Parameters.Repository = 'https://example.invalid/private-feed'
                $script:mockState.Failures = @($script:mockState.HttpError)
                Set-StrictMode -Version 1.0
                $null = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters

                $script:mockState.Warnings | Should-BeCollection -Count 1
                $mockWarning = $script:mockState.Warnings[0]
                $mockWarning | Should-MatchString 'SqlServer'
                $mockWarning | Should-MatchString '22\.2\.0'
                $mockWarning | Should-MatchString '502'
                $mockWarning | Should-MatchString '1/3'
                $mockWarning.Contains('example.invalid') | Should-BeFalse
            }
        }

        It 'Should preserve existing errors with an appended caller error variable' {
            InModuleScope -Parameters @{ MockOperation = $MockOperation } -ScriptBlock {
                $script:mockState.Failures = @($script:mockState.HttpError)
                $mockErrors = @('Earlier caller error')
                Set-StrictMode -Version 1.0
                $null = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters -ErrorVariable +mockErrors

                $mockErrors.Count | Should-Be 1
                $mockErrors[0] | Should-Be 'Earlier caller error'
            }
        }

        It 'Should honor Retry-After <MockHeader> within the delay limit' -ForEach $script:mockRetryHeaders {
            InModuleScope -Parameters @{
                MockOperation = $MockOperation; MockHeader = $MockHeader; MockDelay = $MockDelay; MockAttempts = $MockAttempts
            } -ScriptBlock {
                $script:mockState.HttpError.StatusCode = [System.Enum]::ToObject([System.Net.HttpStatusCode], 429)
                $script:mockState.HttpError | Add-Member -NotePropertyName Response -NotePropertyValue ([PSCustomObject] @{
                    StatusCode = [System.Enum]::ToObject([System.Net.HttpStatusCode], 429)
                    Headers = @{ 'Retry-After' = $MockHeader }
                })
                $script:mockState.Failures = @($script:mockState.HttpError)
                Set-StrictMode -Version 1.0
                if ($MockAttempts -eq 1)
                {
                    { Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters } | Should-Throw
                    Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
                }
                else
                {
                    $mockResult = Invoke-PSResourceAcquisition -Operation $MockOperation -Parameters $script:mockState.Parameters
                    [System.Object]::ReferenceEquals($mockResult, $script:mockState.Resource) | Should-BeTrue
                    $script:mockState.Delays | Should-BeCollection -Count 1
                    $script:mockState.Delays[0] | Should-Be $MockDelay
                }

                $script:mockState.Attempts | Should-Be $MockAttempts
            }
        }
    }

    Context 'When restoring dependencies through the existing resolver' {
        It 'Should recover a transient failure in the <MockParameterName> acquisition' -ForEach $script:mockSavePaths {
            InModuleScope -Parameters @{ MockParameterName = $MockParameterName } -ScriptBlock {
                $mockTokens = $null
                $mockParseErrors = $null
                $mockAst = [System.Management.Automation.Language.Parser]::ParseFile(
                    $script:mockResolverPath, [ref] $mockTokens, [ref] $mockParseErrors
                )
                $mockCommands = @($mockAst.FindAll({
                    param ($Node)
                    $Node -is [System.Management.Automation.Language.CommandAst] -and
                    $Node.GetCommandName() -in @('Save-PSResource', 'Invoke-PSResourceAcquisition') -and
                    $Node.Extent.Text -match [System.Text.RegularExpressions.Regex]::Escape($MockParameterName)
                }, $true))
                $mockCommands | Should-BeCollection -Count 1
                $mockCall = $ExecutionContext.SessionState.Module.NewBoundScriptBlock(
                    [ScriptBlock]::Create($mockCommands[0].Extent.Text)
                )
                $savePowerShellGetParameters = $script:mockState.Parameters.Clone()
                $savePSResourceParameters = $script:mockState.Parameters.Clone()
                $script:mockState.Failures = @($script:mockState.HttpError)
                Set-StrictMode -Version 1.0
                $null = & $mockCall

                $script:mockState.Attempts | Should-Be 2
                $script:mockState.Delays | Should-BeCollection -Count 1
                $script:mockState.Delays[0] | Should-Be 5
            }
        }
    }
}
