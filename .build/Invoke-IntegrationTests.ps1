<#
    .SYNOPSIS
        Runs integration tests and skips remaining tests after the first failure.

    .DESCRIPTION
        Uses the repository build configuration and Pester failure policy to stop
        an integration suite after a failed test or setup block. Retains failed results.

    .PARAMETER TestTag
        The integration matrix tag to run. Accepts the alias PesterTag.

    .PARAMETER TestPath
        The ordered test files for the job. Accepts the alias PesterPath.

    .EXAMPLE
        ./.build/Invoke-IntegrationTests.ps1 -PesterTag $tag -PesterPath $paths

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
param
(
    [Parameter()]
    [Alias('PesterTag')]
    [System.String]
    $TestTag,

    [Parameter()]
    [Alias('PesterPath')]
    [System.String[]]
    $TestPath
)

function Invoke-IntegrationTests
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $TestTag,

        [Parameter(Mandatory = $true)]
        [System.String[]]
        $TestPath
    )

    $repositoryRoot = Split-Path -Path $PSScriptRoot -Parent
    $buildScript = Join-Path -Path $repositoryRoot -ChildPath 'build.ps1'
    & $buildScript -Tasks 'noop'

    $buildInfo = Get-Content -LiteralPath (Join-Path $repositoryRoot 'build.yaml') -Raw | ConvertFrom-Yaml
    $buildInfo.Pester.Configuration.Run.SkipRemainingOnFailure = 'Run'

    & $buildScript -Tasks 'test' -CodeCoverageThreshold 0 -PesterTag $TestTag -PesterPath $TestPath -BuildInfo $buildInfo
}

if ($MyInvocation.InvocationName -ne '.')
{
    Invoke-IntegrationTests @PSBoundParameters
}
