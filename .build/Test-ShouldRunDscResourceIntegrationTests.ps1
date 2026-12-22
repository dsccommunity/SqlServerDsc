<#
    .SYNOPSIS
        Determines if DSC resource integration tests should run based on changed files.

    .DESCRIPTION
        This script analyzes the git diff to determine if DSC resource integration tests
        need to run. It checks if changes affect:
        - DSC resource integration tests or their shared discovery script
        - DSC resources themselves
        - Public commands used by DSC resources or classes
        - Private functions used by those public commands
        - Private functions used by class-based DSC resources
        - Classes used by DSC resources

    .PARAMETER BaseBranch
        The base branch to compare against. Default is 'origin/main'.

    .PARAMETER CurrentBranch
        The current branch or commit to compare. Default is 'HEAD'.

    .PARAMETER UseMergeBase
        When specified, compares the current branch against the merge-base with the base branch
        instead of directly comparing against the base branch. This is useful for comparing
        only the changes introduced by the current branch.

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests -BaseBranch 'origin/main' -CurrentBranch 'HEAD'

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests -BaseBranch 'origin/main' -CurrentBranch 'HEAD' -UseMergeBase

    .OUTPUTS
        System.Boolean. Returns $true if DSC resource integration tests should run, $false otherwise.
#>
[CmdletBinding()]
param
(
    [Parameter()]
    [System.String]
    $BaseBranch = 'origin/main',

    [Parameter()]
    [System.String]
    $CurrentBranch = 'HEAD',

    [Parameter()]
    [System.Management.Automation.SwitchParameter]
    $UseMergeBase
)

<#
    .SYNOPSIS
        Dynamically discovers public commands used by DSC resources and classes.

    .DESCRIPTION
        This function scans all DSC resource and class files to identify which public
        commands from the Public directory are actually used. It searches for command
        usage patterns in the source code.

    .PARAMETER SourcePath
        The source path containing Public, DSCResources, and Classes directories.
        Default is 'source'.

    .EXAMPLE
        Get-PublicCommandsUsedByDscResources

    .EXAMPLE
        Get-PublicCommandsUsedByDscResources -SourcePath 'source'

    .OUTPUTS
        System.String[]. Array of public command names that are used by DSC resources and classes.
#>
function Get-PublicCommandsUsedByDscResources
{
    [CmdletBinding()]
    param
    (
        [Parameter()]
        [System.String]
        $SourcePath = 'source'
    )

    $usedCommands = @()

    # Get all public command names
    $publicCommandFiles = Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -ErrorAction SilentlyContinue
    $publicCommandNames = $publicCommandFiles | ForEach-Object -Process { $_.BaseName }

    if (-not $publicCommandNames)
    {
        Write-Warning "No public commands found in $SourcePath/Public"
        return @()
    }

    # Search in DSC Resources
    $dscResourcesPath = Join-Path -Path $SourcePath -ChildPath 'DSCResources'
    if (Test-Path -Path $dscResourcesPath)
    {
        $dscResourceFiles = Get-ChildItem -Path $dscResourcesPath -Recurse -Filter '*.ps*' -ErrorAction SilentlyContinue
        foreach ($file in $dscResourceFiles)
        {
            $content = Get-Content -Path $file.FullName -Raw -ErrorAction SilentlyContinue
            if ($content)
            {
                foreach ($commandName in $publicCommandNames)
                {
                    # Look for command usage patterns: commandName, & commandName, or | commandName
                    if ($content -match "\b$commandName\b")
                    {
                        $usedCommands += $commandName
                    }
                }
            }
        }
    }

    # Search in Classes
    $classesPath = Join-Path -Path $SourcePath -ChildPath 'Classes'
    if (Test-Path -Path $classesPath)
    {
        $classFiles = Get-ChildItem -Path $classesPath -Filter '*.ps1' -ErrorAction SilentlyContinue
        foreach ($file in $classFiles)
        {
            $content = Get-Content -Path $file.FullName -Raw -ErrorAction SilentlyContinue
            if ($content)
            {
                foreach ($commandName in $publicCommandNames)
                {
                    # Look for command usage patterns: commandName, & commandName, or | commandName
                    if ($content -match "\b$commandName\b")
                    {
                        $usedCommands += $commandName
                    }
                }
            }
        }
    }

    # Return unique commands
    return $usedCommands | Sort-Object -Unique
}

<#
    .SYNOPSIS
        Gets the list of files changed between two git references.

    .DESCRIPTION
        This function retrieves the list of files that have been modified between
        two git references using git diff. It handles various scenarios including
        different diff syntax and untracked files. Optionally can compare against
        the merge-base of the two references.

    .PARAMETER From
        The source git reference (branch, commit, tag).

    .PARAMETER To
        The target git reference (branch, commit, tag).

    .PARAMETER UseMergeBase
        When specified, finds the merge-base between From and To references and
        compares To against that merge-base instead of directly against From.

    .EXAMPLE
        Get-ChangedFiles -From 'origin/main' -To 'HEAD'

    .EXAMPLE
        Get-ChangedFiles -From 'origin/main' -To 'HEAD' -UseMergeBase

    .OUTPUTS
        System.String[]. Array of file paths that have been changed.
#>
function Get-ChangedFiles
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $From,

        [Parameter(Mandatory = $true)]
        [System.String]
        $To,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $UseMergeBase
    )

    try
    {
        $compareFrom = $From

        # If UseMergeBase is specified, find the merge-base between From and To
        if ($UseMergeBase)
        {
            Write-Verbose "Finding merge-base between $From and $To"
            $mergeBase = & git merge-base $From $To 2>&1
            if ($LASTEXITCODE -eq 0 -and $mergeBase)
            {
                $compareFrom = $mergeBase.Trim()
                Write-Verbose "Using merge-base: $compareFrom"
            }
            else
            {
                Write-Warning "Failed to find merge-base between $From and $To. Falling back to direct comparison. Exit code: $LASTEXITCODE. Output: $mergeBase"
                $compareFrom = $From
            }
        }

        # Try different git diff approaches
        $gitDiffOutput = $null

        # First, try the standard diff
        $gitDiffOutput = & git diff --name-only "$compareFrom..$To" 2>&1
        if ($LASTEXITCODE -eq 0 -and $gitDiffOutput)
        {
            return $gitDiffOutput | Where-Object -FilterScript { $_ -and $_.Trim() }
        }

        # If that fails, try without the range syntax
        $gitDiffOutput = & git diff --name-only $compareFrom $To 2>&1
        if ($LASTEXITCODE -eq 0 -and $gitDiffOutput)
        {
            return $gitDiffOutput | Where-Object -FilterScript { $_ -and $_.Trim() }
        }

        # If we're comparing with HEAD and have untracked files, include them
        if ($To -eq 'HEAD')
        {
            $untrackedFiles = & git ls-files --others --exclude-standard 2>&1
            if ($LASTEXITCODE -eq 0 -and $untrackedFiles)
            {
                return $untrackedFiles | Where-Object -FilterScript { $_ -and $_.Trim() }
            }
        }

        Write-Warning "Failed to get git diff between $compareFrom and $To. Exit code: $LASTEXITCODE. Output: $gitDiffOutput"
        return @()
    }
    catch
    {
        Write-Warning "Error getting changed files: $_"
        return @()
    }
}

<#
    .SYNOPSIS
        Gets private functions that a public command depends on.

    .DESCRIPTION
        This function analyzes a public command file to identify which private
        functions it depends on by searching for function calls in the source code.

    .PARAMETER CommandName
        The name of the public command to analyze.

    .PARAMETER SourcePath
        The source path containing Public and Private directories.

    .EXAMPLE
        Get-PrivateFunctionsUsedByCommand -CommandName 'Connect-SqlDscDatabaseEngine' -SourcePath 'source'

    .OUTPUTS
        System.String[]. Array of private function names that are used by the command.
#>
function Get-PrivateFunctionsUsedByCommand
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $CommandName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $SourcePath
    )

    $commandFile = Join-Path -Path $SourcePath -ChildPath "Public/$CommandName.ps1"
    if (-not (Test-Path -Path $commandFile))
    {
        return @()
    }

    $privateFunctions = @()
    $content = Get-Content -Path $commandFile -Raw -ErrorAction SilentlyContinue
    # Look for direct function calls to private functions
    $privateFunctionFiles = Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath "Private") -Filter "*.ps1" | Select-Object -ExpandProperty BaseName
    foreach ($privateFunction in $privateFunctionFiles)
    {
        if ($content -match "\b$privateFunction\b")
        {
            $privateFunctions += $privateFunction
        }
    }

    return $privateFunctions
}

<#
    .SYNOPSIS
        Gets private functions that class-based DSC resources depend on.

    .DESCRIPTION
        This function analyzes class-based DSC resource files (those with [DscResource(...)]
        decoration) to identify which private functions they depend on by searching for
        function calls in the source code.

    .PARAMETER SourcePath
        The source path containing Classes and Private directories.

    .EXAMPLE
        Get-PrivateFunctionsUsedByClassResources -SourcePath 'source'

    .OUTPUTS
        System.String[]. Array of private function names that are used by class-based DSC resources.
#>
function Get-PrivateFunctionsUsedByClassResources
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $SourcePath
    )

    $privateFunctions = @()
    $classesPath = Join-Path -Path $SourcePath -ChildPath 'Classes'

    if (-not (Test-Path -Path $classesPath))
    {
        return @()
    }

    # Get all private function names
    $privateFunctionFiles = Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath "Private") -Filter "*.ps1" -ErrorAction SilentlyContinue
    if (-not $privateFunctionFiles)
    {
        return @()
    }

    $privateFunctionNames = $privateFunctionFiles | Select-Object -ExpandProperty BaseName

    # Get all class files and check if they have [DscResource(...)] decoration
    $classFiles = Get-ChildItem -Path $classesPath -Filter '*.ps1' -ErrorAction SilentlyContinue
    foreach ($file in $classFiles)
    {
        $content = Get-Content -Path $file.FullName -Raw -ErrorAction SilentlyContinue
        if ($content)
        {
            # Check if this is a class-based DSC resource (has [DscResource(...)] decoration)
            if ($content -match '\[DscResource\([^\]]*\)\]')
            {
                # Look for private function usage in this class-based DSC resource
                foreach ($privateFunction in $privateFunctionNames)
                {
                    if ($content -match "\b$privateFunction\b")
                    {
                        $privateFunctions += $privateFunction
                    }
                }
            }
        }
    }

    # Return unique private functions
    return $privateFunctions | Sort-Object -Unique
}

<#
    .SYNOPSIS
        Main function that determines if DSC resource integration tests should run.

    .DESCRIPTION
        This function analyzes the changes between two git references and determines
        if DSC resource integration tests should run based on the files that have
        been modified. It returns true if a DSC resource integration test file
        or the shared integration discovery script changed. It then performs an
        optimized analysis by checking if any changes exist under the source/
        folder. If no source changes are detected, it skips the expensive analysis
        and returns false. Otherwise, it checks for changes to DSC resources,
        classes, public commands used by DSC resources, private functions used by
        those public commands, and private functions used by class-based DSC
        resources.
    .PARAMETER BaseBranch
        The base branch to compare against. Default is 'origin/main'.

    .PARAMETER CurrentBranch
        The current branch or commit to compare. Default is 'HEAD'.

    .PARAMETER UseMergeBase
        When specified, compares the current branch against the merge-base with the base branch
        instead of directly comparing against the base branch. This is useful for comparing
        only the changes introduced by the current branch.

    .PARAMETER SourcePath
        The source path containing the source code directories. Default is 'source'.

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests -BaseBranch 'origin/main' -CurrentBranch 'feature-branch'

    .EXAMPLE
        Test-ShouldRunDscResourceIntegrationTests -BaseBranch 'origin/main' -CurrentBranch 'feature-branch' -UseMergeBase

    .OUTPUTS
        System.Boolean. Returns $true if DSC resource integration tests should run, $false otherwise.
#>
function Test-ShouldRunDscResourceIntegrationTests
{
    [CmdletBinding()]
    param
    (
        [Parameter()]
        [System.String]
        $BaseBranch = 'origin/main',

        [Parameter()]
        [System.String]
        $CurrentBranch = 'HEAD',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $UseMergeBase,

        [Parameter()]
        [System.String]
        $SourcePath = 'source'
    )

    Write-Host "##[section]Analyzing DSC Resource Integration Test Requirements"
    if ($UseMergeBase)
    {
        Write-Host "Analyzing changes introduced by $CurrentBranch since merge-base with $BaseBranch..."
    }
    else
    {
        Write-Host "Analyzing changes between $BaseBranch and $CurrentBranch..."
    }
    Write-Host ""

    $changedFiles = Get-ChangedFiles -From $BaseBranch -To $CurrentBranch -UseMergeBase:$UseMergeBase

    if (-not $changedFiles)
    {
        Write-Warning "No changed files detected. DSC resource integration tests will run by default."
        Write-Host ""
        return $true
    }

    Write-Host "##[group]Changed Files"
    $changedFiles | ForEach-Object -Process { Write-Host "  $_" }
    Write-Host "##[endgroup]"
    Write-Host ""

    # Check test files and shared discovery before skipping changes outside the source folder.
    $changedIntegrationTests = $changedFiles | Where-Object -FilterScript {
        $_ -match '^tests/Integration/Resources/' -or
        $_ -eq 'tests/Pester.BeforeContainer.ps1' -or
        $_ -eq 'tests/Integration/Pester.BeforeContainer.ps1'
    }

    if ($changedIntegrationTests)
    {
        Write-Warning "DSC resource integration test files have been modified. DSC resource integration tests will run."
        Write-Host "##[group]Changed Integration Test Files"
        $changedIntegrationTests | ForEach-Object -Process { Write-Host "  $_" }
        Write-Host "##[endgroup]"
        Write-Host ""
        return $true
    }

    # Early optimization: Check if any changes are under the source folder
    $sourcePrefix = '^' + [regex]::Escape((($SourcePath -replace '\\','/') -replace '/+$','')) + '/'
    $changedSourceFiles = $changedFiles | Where-Object -FilterScript { $_ -match $sourcePrefix }
    if (-not $changedSourceFiles)
    {
        Write-Host "No changes detected under the source folder. DSC resource integration tests can be skipped."
        Write-Host ""
        return $false
    }

    # Get list of public commands used by DSC resources dynamically (only when needed)
    $PublicCommandsUsedByDscResources = Get-PublicCommandsUsedByDscResources -SourcePath $SourcePath
    Write-Host "Discovered $($PublicCommandsUsedByDscResources.Count) public commands used by DSC resources and classes."
    Write-Host ""

    # Check if any DSC resources are directly changed
    $changedDscResources = $changedFiles | Where-Object -FilterScript { $_ -match '^source/DSCResources/' -or $_ -match '^source/Classes/' }
    if ($changedDscResources)
    {
        Write-Warning "DSC resources or classes have been modified. DSC resource integration tests will run."
        Write-Host "##[group]Changed DSC Resources/Classes"
        $changedDscResources | ForEach-Object -Process { Write-Host "  $_" }
        Write-Host "##[endgroup]"
        Write-Host ""
        return $true
    }

    # Check if any public commands used by DSC resources are changed
    $changedPublicCommands = $changedFiles | Where-Object -FilterScript { $_ -match '^source/Public/(.+)\.ps1$' } |
        ForEach-Object -Process { [System.IO.Path]::GetFileNameWithoutExtension((Split-Path -Path $_ -Leaf)) }

    $affectedCommands = $changedPublicCommands | Where-Object -FilterScript { $_ -in $PublicCommandsUsedByDscResources }
    if ($affectedCommands)
    {
        Write-Warning "Public commands used by DSC resources have been modified. DSC resource integration tests will run."
        Write-Host "##[group]Affected Commands"
        $affectedCommands | ForEach-Object -Process { Write-Host "  $_" }
        Write-Host "##[endgroup]"
        Write-Host ""
        return $true
    }

    # Check if any private functions used by the affected public commands or class-based DSC resources are changed
    $changedPrivateFunctions = $changedFiles | Where-Object -FilterScript { $_ -match '^source/Private/(.+)\.ps1$' } |
        ForEach-Object -Process { [System.IO.Path]::GetFileNameWithoutExtension((Split-Path -Path $_ -Leaf)) }

    $affectedPrivateFunctions = @()

    # Check private functions used by public commands
    foreach ($command in $PublicCommandsUsedByDscResources)
    {
        $privateFunctionsUsed = Get-PrivateFunctionsUsedByCommand -CommandName $command -SourcePath $SourcePath
        $affectedPrivateFunctions += $privateFunctionsUsed | Where-Object -FilterScript { $_ -in $changedPrivateFunctions }
    }

    # Check private functions used by class-based DSC resources
    $privateFunctionsUsedByClassResources = Get-PrivateFunctionsUsedByClassResources -SourcePath $SourcePath
    $affectedPrivateFunctions += $privateFunctionsUsedByClassResources | Where-Object -FilterScript { $_ -in $changedPrivateFunctions }

    # Remove duplicates
    $affectedPrivateFunctions = $affectedPrivateFunctions | Sort-Object -Unique

    if ($affectedPrivateFunctions)
    {
        Write-Warning "Private functions used by DSC resource-related public commands or class-based DSC resources have been modified. DSC resource integration tests will run."
        Write-Host "##[group]Affected Private Functions"
        $affectedPrivateFunctions | ForEach-Object -Process { Write-Host "  $_" }
        Write-Host "##[endgroup]"
        Write-Host ""
        return $true
    }

    Write-Host "No changes detected that would affect DSC resources. DSC resource integration tests can be skipped."
    Write-Host ""
    return $false
}

# If script is run directly (not imported), execute the main function
if ($MyInvocation.InvocationName -ne '.')
{
    $shouldRun = Test-ShouldRunDscResourceIntegrationTests -BaseBranch $BaseBranch -CurrentBranch $CurrentBranch -UseMergeBase:$UseMergeBase

    # Provide clear final result with appropriate color coding
    Write-Host "##[section]Test Requirements Decision"
    if ($shouldRun)
    {
        Write-Warning "RESULT: DSC resource integration tests WILL RUN"
    }
    else
    {
        Write-Host "RESULT: DSC resource integration tests will be SKIPPED"
    }

    # Return the boolean value for pipeline script to use
    return $shouldRun
}
