[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    if (-not (Get-Module -Name DscResource.Test -ListAvailable))
    {
        & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
    }

    Import-Module DscResource.Test -ErrorAction 'Stop'
    Import-Module "$PSScriptRoot/../TestHelpers/IntegrationMediaDownload.psm1" -Force -ErrorAction 'Stop'
}

Describe 'Integration media acquisition callers' {
    BeforeDiscovery {
        $mockCallers = @()
        foreach ($path in @(
            'tests/Integration/Commands/Prerequisites.Integration.Tests.ps1'
            'tests/Integration/Resources/DSC_SqlSetup.Integration.Tests.ps1'
            'tests/Integration/Resources/DSC_SqlRSSetup.Integration.Tests.ps1'
        ))
        {
            $tokens = $null
            $parseErrors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile(
                (Join-Path "$PSScriptRoot/../.." $path), [ref] $tokens, [ref] $parseErrors)
            $commands = $ast.FindAll({
                param ($node)
                $node -is [System.Management.Automation.Language.CommandAst] -and
                $node.GetCommandName() -eq 'Save-SqlIntegrationMediaFile'
            }, $true)

            foreach ($command in $commands)
            {
                $mockCallers += @{
                    Caller = '{0}:{1}' -f (Split-Path $path -Leaf), $command.Extent.StartLineNumber
                    DownloadCall = $command.Extent.Text
                }
            }
        }

        if ($mockCallers.Count -ne 11)
        {
            throw 'Expected nine command prerequisites and two resource media download call sites.'
        }
    }

    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        $script:previousTemp = $env:TEMP
        $env:TEMP = $TestDrive
        $script:mockFolder = $TestDrive
        function Get-TemporaryFolder { $script:mockFolder }

        $PSDefaultParameterValues['Mock:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Should-Invoke:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = 'IntegrationMediaDownload'
        $script:mockCallerState = InModuleScope -ScriptBlock {
            $script:mockCallerState = @{}
            $script:mockCallerState
        }

        Mock Start-Sleep
        Mock Open-SqlIntegrationMediaResponse {
            if ($script:mockCallerState.Failures -gt 0)
            {
                $script:mockCallerState.Failures--
                throw $script:mockCallerState.Error
            }

            $response = [pscustomobject] @{ ContentLength = 8 }
            $response | Add-Member -MemberType ScriptMethod -Name GetResponseStream -Value {
                [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('complete'))
            }
            $response | Add-Member -MemberType ScriptMethod -Name Dispose -Value { $null = 1 }
            return $response
        }
    }

    BeforeEach {
        $url = 'https://example.test/media.iso'
        $script:mockSourceMediaUrl = 'https://example.test/setup.exe'
        $ConfigurationData = @{ AllNodes = @{
            ImagePath = (Join-Path $TestDrive 'resource.iso')
            MediaPath = (Join-Path $TestDrive 'resource.exe')
        } }
        $script:mockCallerState.Failures = 1
    }

    AfterAll {
        $env:TEMP = $script:previousTemp
        $env:SqlServerDscCI = $script:previousCI
        $PSDefaultParameterValues.Remove('Mock:ModuleName')
        $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
        $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    }

    It 'Should recover a transient failure at <Caller>' -ForEach $mockCallers {
        $script:mockCallerState.Error = [System.Net.WebException]::new(
            'Connection closed', $null, [System.Net.WebExceptionStatus]::ReceiveFailure, $null)
        $result = & ([scriptblock]::Create($DownloadCall))

        $result | Should-HaveType ([System.IO.FileInfo])
        Get-Content -LiteralPath $result.FullName | Should-Be 'complete'
        Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 2 -Scope It
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It
    }

    It 'Should stop after a permanent failure at <Caller>' -ForEach $mockCallers {
        $script:mockCallerState.Error = [System.Exception]::new('Unauthorized')
        $script:mockCallerState.Error | Add-Member -MemberType NoteProperty -Name Response -Value (
            [pscustomobject] @{ StatusCode = 401; Headers = @{} })
        { & ([scriptblock]::Create($DownloadCall)) } | Should-Throw

        Should-Invoke -CommandName Open-SqlIntegrationMediaResponse -Exactly -Times 1 -Scope It
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
    }
}
