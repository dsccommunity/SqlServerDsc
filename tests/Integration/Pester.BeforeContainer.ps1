<#
    .SYNOPSIS
        Loads DscResource.Test for integration test discovery.

    .DESCRIPTION
        Pester 6.2.0 or later runs this script before it discovers each test file
        under tests/Integration. If DscResource.Test is unavailable, the script
        runs the noop build task before it tries to import the module.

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
}
