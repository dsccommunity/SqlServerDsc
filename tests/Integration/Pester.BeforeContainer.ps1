<#
    .SYNOPSIS
        Loads test dependencies and acquires integration media during discovery.

    .DESCRIPTION
        Pester 6.2.0 or later runs this script before it discovers each test file
        under tests/Integration. If DscResource.Test is unavailable, the script
        runs the noop build task before it tries to import the module.
        TEST_CONFIGURATION selects the SQL ISO and, for command Reporting
        Services categories, the standalone installer. Acquisition errors fail
        discovery before runtime setup. Completed files and terminal errors are
        reused across the ordered containers.

    .NOTES
        When CI selects Commands/Prerequisites.Integration.Tests.ps1, Pester
        runs this script before it discovers the Prerequisites suite.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Keep only the error stream from the build.
                & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }

    $localizedDataParameters = @{
        BindingVariable = 'mediaLocalizedData'
        BaseDirectory = "$PSScriptRoot/../TestHelpers"
        FileName = 'IntegrationMediaDownload.strings.psd1'
        ErrorAction = 'Stop'
    }
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    Import-LocalizedData @localizedDataParameters
    $ErrorActionPreference = $previousErrorActionPreference
    if ([System.String]::IsNullOrEmpty($env:TEST_CONFIGURATION))
    {
        throw $mediaLocalizedData.TestConfigurationRequired
    }

    Import-Module -Name "$PSScriptRoot/../TestHelpers/IntegrationMediaDownload.psm1" -ErrorAction 'Stop'
    $env:IsoImagePath = (Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION).FullName

    if ($env:TEST_CONFIGURATION -eq 'Integration_PowerBI' -or $env:TEST_CONFIGURATION -like '*_RS')
    {
        $env:ReportingServicesMediaPath = (
            Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION -ReportingServices
        ).FullName
    }
}
