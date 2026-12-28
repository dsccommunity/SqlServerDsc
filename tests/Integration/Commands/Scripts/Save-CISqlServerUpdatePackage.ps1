<#
    .SYNOPSIS
        Gets an exact SQL Server 2022 update for a servicing integration test.

    .DESCRIPTION
        Saves the approved build by KB to the fixture directory for the CI job.
        Validates a cached file before returning it. Test cases can then copy
        the file to the approved directory to control when it is available.

    .PARAMETER KB
        The Knowledge Base identifier for the fixture.

    .EXAMPLE
        ./Save-CISqlServerUpdatePackage.ps1 -KB KB5022375

    .INPUTS
        None.

    .OUTPUTS
        `System.IO.FileInfo`

        The validated executable.
#>
[CmdletBinding()]
[OutputType([System.IO.FileInfo])]
param
(
    [Parameter(Mandatory = $true)]
    [ValidateSet('KB5022375', 'KB5038325', 'KB5042578', 'KB5042211')]
    [System.String]
    $KB
)

$fixtureDirectory = $env:SQLSERVICING_FIXTURE_PATH

if ([System.String]::IsNullOrWhiteSpace($fixtureDirectory))
{
    throw 'Set SQLSERVICING_FIXTURE_PATH to the servicing integration fixture directory.'
}

$expectedBuilds = @{
    KB5022375 = [System.Version] '16.0.4003.1'
    KB5038325 = [System.Version] '16.0.4135.4'
    KB5042578 = [System.Version] '16.0.4140.3'
    KB5042211 = [System.Version] '16.0.1125.1'
}

$filePath = Join-Path -Path $fixtureDirectory -ChildPath "SQLServer2022-$KB-x64.exe"

if (-not (Test-Path -LiteralPath $filePath -PathType 'Leaf' -ErrorAction 'Stop'))
{
    $null = Save-SqlDscServerUpdatePackage -KB $KB -DestinationPath $filePath -Force -ErrorAction 'Stop'
}

$expectedBuild = $expectedBuilds[$KB]
$verified = Test-SqlDscServerUpdatePackage -FilePath $filePath -KB $KB -Version $expectedBuild -ErrorAction 'Stop'

if (-not $verified)
{
    throw "Fixture $KB is invalid or does not contain SQL Server build $expectedBuild."
}

Get-Item -LiteralPath $filePath -ErrorAction 'Stop'
