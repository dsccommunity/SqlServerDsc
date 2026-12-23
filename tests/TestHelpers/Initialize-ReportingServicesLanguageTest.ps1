<#
    .SYNOPSIS
        Sets up a failed language lookup followed by a successful lookup.

    .DESCRIPTION
        Provides a pair of Reporting Services configurations and a mock
        for the operating system lookup used by the language regression tests.
        Each test initializes the mock call count to zero before invocation.

    .EXAMPLE
        . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
param ()

$mockFailure = [System.UnauthorizedAccessException]::new('Cannot read Win32_OperatingSystem.')
$mockConfigurations = @(
    [PSCustomObject] @{ InstanceName = 'FailedInstance'; ServiceName = 'ReportServer' }
    [PSCustomObject] @{ InstanceName = 'NextInstance'; ServiceName = 'ReportServer' }
)

Mock -CommandName Get-OperatingSystem -MockWith {
    $mockLookupState.Count++

    if ($mockLookupState.Count -eq 1)
    {
        throw $mockFailure
    }

    return [PSCustomObject] @{ OSLanguage = 1053 }
}
