<#
    .SYNOPSIS
        Runs one isolated SQL Server servicing suite in Windows CI.

    .DESCRIPTION
        Provisions a fresh SQL Server 2022 RTM instance and checks the bundled
        restart dependency. Runs each selected Pester file in sequence. Stops
        before the next file if the current file fails, the expected build
        cannot be verified or Windows requires a reboot.

    .PARAMETER Suite
        Selects a command, LCM or DSC v3 suite and its servicing branch.

    .PARAMETER ListTests
        Lists the selected integration test files without executing them.

    .EXAMPLE
        ./tests/Integration/Commands/Scripts/Invoke-CISqlServerServicing.ps1 -Suite CommandsCu

    .EXAMPLE
        ./tests/Integration/Commands/Scripts/Invoke-CISqlServerServicing.ps1 -Suite LcmGdr -ListTests

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Test file paths when ListTests is supplied.
#>
[CmdletBinding()]
[OutputType([System.String])]
param
(
    [Parameter(Mandatory = $true)]
    [ValidateSet('CommandsCu', 'CommandsGdr', 'LcmGdr', 'DscV3Gdr')]
    [System.String]
    $Suite,

    [Parameter()]
    [System.Management.Automation.SwitchParameter]
    $ListTests
)

$ErrorActionPreference = 'Stop'

$rtm = @{
    ExpectedVersion = [System.Version] '16.0.1000.6'
    ExpectedBranch  = 'Rtm'
}

$cu1 = @{
    ExpectedVersion = [System.Version] '16.0.4003.1'
    ExpectedKB      = 'KB5022375'
    ExpectedBranch  = 'CumulativeUpdate'
}

$cu14Security = @{
    ExpectedVersion = [System.Version] '16.0.4140.3'
    ExpectedKB      = 'KB5042578'
    ExpectedBranch  = 'CumulativeUpdate'
}

$gdr = @{
    ExpectedVersion = [System.Version] '16.0.1125.1'
    ExpectedKB      = 'KB5042211'
    ExpectedBranch  = 'Gdr'
}

$tests = @(switch ($Suite)
    {
        'CommandsCu'
        {
            # Inspect and stage media before changing the instance.
            'Commands/Get-SqlDscDatabaseEngineBuild'
            'Commands/Save-SqlDscServerUpdatePackage'
            'Commands/Find-SqlDscServerUpdatePackage'
            'Commands/Get-SqlDscServerUpdatePackage'
            'Commands/Test-SqlDscServerUpdatePackage'
            'Commands/Remove-SqlDscServerUpdatePackageFile'
            'Commands/Install-SqlDscServerUpdatePackage'
            'Commands/Test-SqlDscServerUpdate'
            'Commands/Update-SqlDscServerPatchLevel'
        }

        'CommandsGdr'
        {
            'Commands/Get-SqlDscDatabaseEngineBuild'
            'Commands/Update-SqlDscServerPatchLevel'
        }

        'LcmGdr'
        {
            'Resources/DSC_SqlServerUpdatePackageFile'
            'Resources/DSC_SqlServerUpdate'
        }

        'DscV3Gdr'
        {
            'Resources/DSCv3_SqlServerUpdatePackageFile'
            'Resources/DSCv3_SqlServerUpdate'
        }
    })

if ($ListTests)
{
    return $tests | ForEach-Object -Process { "tests/Integration/$_.Integration.Tests.ps1" }
}

if ($env:TF_BUILD -ne 'True' -or ($PSVersionTable.PSEdition -ne 'Desktop' -and -not $IsWindows))
{
    throw 'Run servicing integration tests only on an isolated Windows Azure Pipelines agent.'
}

$env:TEST_CONFIGURATION = 'Integration_SQL2022'
$env:SQLSERVICING_SUITE = $Suite
$env:SQLSERVICING_SCENARIO = if ($Suite -eq 'CommandsCu') { 'Cu' } else { 'Gdr' }
$env:SQLSERVICING_INSTANCE = 'DSCSQLTEST'
$jobDirectory = Join-Path -Path $env:AGENT_TEMPDIRECTORY -ChildPath ('SqlServicing_{0}' -f [System.Guid]::NewGuid().ToString('N'))
$env:SQLSERVICING_FIXTURE_PATH = Join-Path -Path $jobDirectory -ChildPath 'Fixtures'
$env:SQLSERVICING_APPROVED_PATH = Join-Path -Path $jobDirectory -ChildPath 'Approved'
$null = New-Item -Path $env:SQLSERVICING_FIXTURE_PATH, $env:SQLSERVICING_APPROVED_PATH -ItemType 'Directory' -Force

./build.ps1 -Tasks noop
Import-Module -Name './tests/TestHelpers/CommonTestHelper.psm1' -ErrorAction 'Stop'
Import-Module -Name './tests/TestHelpers/IntegrationMediaReadiness.psm1' -ErrorAction 'Stop'
Remove-PowerShellModuleFromCI -Name @('SqlServer', 'SQLPS')
Install-SqlServerModuleForCI -Version '22.2.0' -ErrorAction 'Stop'
Import-Module -Name 'SqlServerDsc' -ErrorAction 'Stop'
Import-SqlDscPreferredModule -ErrorAction 'Stop'
Import-Module -Name 'Pester' -MinimumVersion '6.2.0' -ErrorAction 'Stop'

& "$PSScriptRoot/Assert-CIPendingRestartDependency.ps1"

$sqlServerDsc = Get-Module -Name 'SqlServerDsc'

if (& $sqlServerDsc { Test-PendingRestart -ErrorAction 'Stop' })
{
    throw "Windows requires a reboot before RTM Setup. All $Suite scenarios remain unverified."
}

$isoUrl = 'https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso'
$media = Save-SqlDscSqlServerMediaFile -Url $isoUrl -DestinationPath $jobDirectory -Force -Quiet -ErrorAction 'Stop'
$mountedImage = Mount-DiskImage -ImagePath $media.FullName -ErrorAction 'Stop'

try
{
    $volume = Wait-SqlIntegrationMediaVolume -DiskImage $mountedImage
    $currentIdentity = [System.Security.Principal.WindowsIdentity]::GetCurrent()

    try
    {
        $agentAccount = $currentIdentity.Name
    }
    finally
    {
        $currentIdentity.Dispose()
    }

    # LCM uses Local System. Command and DSC v3 tests use the agent identity.
    $installParameters = @{
        Install              = $true
        AcceptLicensingTerms = $true
        InstanceName         = $env:SQLSERVICING_INSTANCE
        Features             = @('SQLENGINE')
        SqlSysAdminAccounts  = @($agentAccount, 'NT AUTHORITY\SYSTEM')
        UpdateEnabled        = $false
        MediaPath            = $volume.DrivePath
        Force                = $true
        ErrorAction          = 'Stop'
    }

    $null = Install-SqlDscServer @installParameters
}
finally
{
    $null = Dismount-DiskImage -ImagePath $media.FullName -ErrorAction 'Stop'
    Remove-Item -LiteralPath $media.FullName -Force -ErrorAction 'Stop'
}

$currentState = $rtm
$endStateByTest = @{
    'Commands/Install-SqlDscServerUpdatePackage' = $cu1
    'Commands/Update-SqlDscServerPatchLevel'     = if ($Suite -eq 'CommandsCu') { $cu14Security } else { $gdr }
    'Resources/DSC_SqlServerUpdate'             = $gdr
    'Resources/DSCv3_SqlServerUpdate'           = $gdr
}

$resultDirectory = New-Item -Path 'output/testResults' -ItemType 'Directory' -Force

for ($index = 0; $index -lt $tests.Count; $index++)
{
    $test = $tests[$index]
    $outstanding = $tests[$index..($tests.Count - 1)] -join ', '
    & "$PSScriptRoot/Assert-CISqlServerUpdate.ps1" @currentState -RemainingCoverage $outstanding

    $testPath = "tests/Integration/$test.Integration.Tests.ps1"
    $testName = Split-Path -Path $test -Leaf
    $testResultPath = Join-Path -Path $resultDirectory.FullName -ChildPath "NUnit_$testName.xml"
    $configuration = New-PesterConfiguration -Hashtable @{
        Run = @{
            Path     = @($testPath)
            PassThru = $true
        }
        Filter = @{
            Tag = @($env:TEST_CONFIGURATION)
        }
        Output = @{
            Verbosity = 'Detailed'
        }
        Should = @{
            DisableV5 = $true
        }
        TestResult = @{
            Enabled      = $true
            OutputFormat = 'NUnitXml'
            OutputPath   = $testResultPath
        }
    }

    $testRun = Invoke-Pester -Configuration $configuration

    if ($testRun.Result -ne 'Passed' -or $testRun.PassedCount -eq 0)
    {
        throw "The selected tests in '$testPath' did not complete successfully. This job could not verify $outstanding."
    }

    if ($endStateByTest.ContainsKey($test))
    {
        $currentState = $endStateByTest[$test]
    }

    & "$PSScriptRoot/Assert-CISqlServerUpdate.ps1" @currentState -RemainingCoverage $outstanding
}
