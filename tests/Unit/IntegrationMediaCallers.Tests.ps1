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

    Import-Module "$PSScriptRoot/../TestHelpers/IntegrationMediaDownload.psm1" -Force -ErrorAction 'Stop'
}

Describe 'Initialize-SqlIntegrationMedia' {
    BeforeDiscovery {
        $mockConfigurations = @(
            @{ Configuration = 'Integration_SQL2016'; Year = '2016' }
            @{ Configuration = 'Integration_SQL2017'; Year = '2017' }
            @{ Configuration = 'Integration_SQL2019'; Year = '2019' }
            @{ Configuration = 'Integration_SQL2022'; Year = '2022' }
            @{ Configuration = 'Integration_SQL2025'; Year = '2025' }
            @{ Configuration = 'Integration_SQL2017_RS'; Year = '2017' }
            @{ Configuration = 'Integration_SQL2019_RS'; Year = '2019' }
            @{ Configuration = 'Integration_SQL2022_RS'; Year = '2022' }
            @{ Configuration = 'Integration_PowerBI'; Year = '2022' }
        )
        $mockReportingConfigurations = @(
            @{ Configuration = 'Integration_SQL2017'; Identifier = 'e6477a2a'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_SQL2019'; Identifier = '1aaa9177'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_SQL2022'; Identifier = '832616ff'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_SQL2017_RS'; Identifier = 'e6477a2a'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_SQL2019_RS'; Identifier = '1aaa9177'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_SQL2022_RS'; Identifier = '832616ff'; FileName = 'SQLServerReportingServices.exe' }
            @{ Configuration = 'Integration_PowerBI'; Identifier = '2739a88a'; FileName = 'PowerBIReportServer.exe' }
        )
    }

    BeforeAll {
        $script:previousCI = $env:SqlServerDscCI
        $env:SqlServerDscCI = $true
        $PSDefaultParameterValues['Mock:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Should-Invoke:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = 'IntegrationMediaDownload'
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = 'IntegrationMediaDownload'
        $script:mockState = InModuleScope -ScriptBlock {
            $script:mockState = @{}
            $script:mockState
        }
        $mockExistingPath = Join-Path $TestDrive 'SQL2019.iso'
        Set-Content -LiteralPath $mockExistingPath -Value 'complete'
        $script:mockExistingFile = Get-Item -LiteralPath $mockExistingPath
        Mock Test-Path {
            if ($LiteralPath -like '*.config.json') { return $script:mockState.ConfigurationExists }
            return $script:mockState.Exists
        }
        Mock Get-Content { $script:mockState.ConfigurationJson }
        Mock Get-Item { $script:mockState.ExistingFile }
        Mock Save-SqlIntegrationMediaFile {
            if ($script:mockState.Fail) { throw 'Fixture exhausted transfer' }
            $script:mockState.Uri = [string] $Uri
            return [System.IO.FileInfo]::new($DestinationPath)
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock { $script:mediaDiscoveryErrors.Clear() }
        $script:mockState.Exists = $false
        $script:mockState.Fail = $false
        $script:mockState.ConfigurationExists = $false
        $script:mockState.ExistingFile = $script:mockExistingFile
    }

    AfterAll {
        $env:SqlServerDscCI = $script:previousCI
        foreach ($key in @('Mock:ModuleName', 'Should-Invoke:ModuleName', 'Should-NotInvoke:ModuleName', 'InModuleScope:ModuleName'))
        {
            $PSDefaultParameterValues.Remove($key)
        }
    }

    Context 'When selecting the SQL ISO for <Configuration>' -ForEach $mockConfigurations {
        It 'Should preserve the configured SQL version and resource ISO name' {
            $result = Initialize-SqlIntegrationMedia -Configuration $Configuration
            $result.Name | Should-Be "SQL$Year.iso"
            $script:mockState.Uri | Should-BeLikeString "*SQLServer$Year*"
        }
    }

    Context 'When selecting the installer for <Configuration>' -ForEach $mockReportingConfigurations {
        It 'Should preserve the Reporting Services download and installer filename' {
            $result = Initialize-SqlIntegrationMedia -Configuration $Configuration -ReportingServices
            $result.Name | Should-Be $FileName
            $script:mockState.Uri | Should-BeLikeString "*$Identifier*"
        }
    }

    Context 'When discovery visits multiple files' {
        It 'Should reuse an existing completed media file' {
            $script:mockState.Exists = $true
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019'
            $result.FullName | Should-Be $script:mockExistingFile.FullName
            Should-NotInvoke Save-SqlIntegrationMediaFile -Scope It
        }

        It 'Should rethrow a terminal error without downloading the failed media again' {
            $script:mockState.Fail = $true
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' } | Should-Throw
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' } | Should-Throw
            Should-Invoke Save-SqlIntegrationMediaFile -Exactly -Times 1 -Scope It
        }

        It 'Should reuse an existing ISO after the installer fails' {
            $script:mockState.Fail = $true
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' -ReportingServices } | Should-Throw
            $script:mockState.Exists = $true
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019'

            $result.FullName | Should-Be $script:mockExistingFile.FullName
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' -ReportingServices } | Should-Throw
            Should-Invoke Save-SqlIntegrationMediaFile -Exactly -Times 1 -Scope It
        }

        It 'Should acquire an installer after an independent ISO failure' {
            $script:mockState.Fail = $true
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' } | Should-Throw
            $script:mockState.Fail = $false
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' -ReportingServices

            $result.Name | Should-Be 'SQLServerReportingServices.exe'
            Should-Invoke Save-SqlIntegrationMediaFile -Exactly -Times 2 -Scope It
        }

        It 'Should keep a failure in another configuration separate' {
            $script:mockState.Fail = $true
            { Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' } | Should-Throw
            $script:mockState.Fail = $false
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2022'
            $result.Name | Should-Be 'SQL2022.iso'
        }
    }

    Context 'When resource configuration overrides the media path' {
        BeforeDiscovery {
            $mockMediaKinds = @(
                @{ Reporting = $false; Property = 'ImagePath'; FileName = 'custom.iso' }
                @{ Reporting = $true; Property = 'MediaPath'; FileName = 'custom.exe' }
            )
        }

        It 'Should acquire missing media at the configured <Property>' -ForEach $mockMediaKinds {
            $mockPath = Join-Path $TestDrive $FileName
            $script:mockState.ConfigurationExists = $true
            $script:mockState.ConfigurationJson = @{ AllNodes = @(@{ $Property = $mockPath }) } | ConvertTo-Json
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' -ReportingServices:$Reporting

            $result.FullName | Should-Be $mockPath
        }

        It 'Should reuse completed media at the configured <Property>' -ForEach $mockMediaKinds {
            $script:mockState.ConfigurationExists = $true
            $script:mockState.ConfigurationJson = @{ AllNodes = @(@{ $Property = $script:mockExistingFile.FullName }) } | ConvertTo-Json
            $script:mockState.Exists = $true
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019' -ReportingServices:$Reporting

            $result.FullName | Should-Be $script:mockExistingFile.FullName
            Should-NotInvoke Save-SqlIntegrationMediaFile -Scope It
        }
    }

    Context 'When TMP differs from the consumer TEMP directory' {
        BeforeAll {
            $script:mockPreviousTmp = $env:TMP
            $env:TMP = $TestDrive
        }

        AfterAll {
            $env:TMP = $script:mockPreviousTmp
        }

        It 'Should acquire media in the directory used by resource configuration' {
            $result = Initialize-SqlIntegrationMedia -Configuration 'Integration_SQL2019'

            $mockExpectedFile = [System.IO.FileInfo]::new((Join-Path $env:TEMP 'SQL2019.iso'))
            $result.FullName | Should-Be $mockExpectedFile.FullName
        }
    }

}
