# .build scripts

Documentation for the SqlServerDsc module build and pipeline scripts.

## `Invoke-PSResourceAcquisition.ps1`

This helper retries individual `Save-PSResource` and `Install-PSResource`
operations after identified transient HTTP failures. It is used by the
PSResourceGet dependency restore paths, the pinned SqlServer integration
prerequisites, and the SqlServer and PSDSC installations in Azure Pipelines.

### Retry policy

- Make at most three acquisition attempts, with five- and ten-second delays.
- Retry HTTP 408, 429, 500, 502, 503, and 504. Read typed status information
  through the exception chain first; use the PSResourceGet message pattern
  `Response status code does not indicate success: <status>` only as a fallback.
- For HTTP 429, honor a valid `Retry-After` delta or HTTP date when it requires
  a longer delay, up to 60 seconds per delay. If the server requests more than
  60 seconds, propagate the error without another attempt. Missing, invalid,
  or expired values use the normal backoff.
- Propagate other errors immediately, including authentication, package/version
  lookup, filesystem, and failures without an identified eligible HTTP status.
  Rethrow the final acquisition error when retries are exhausted.

The attempt count bounds retries, not total elapsed time: an in-flight
PSResourceGet call can still take time to return. Warnings identify the resource,
version, HTTP status, attempt, and delay without printing repository URLs or
the complete parameter set.

### Calling the helper

Dot-source the helper, then pass the existing acquisition parameters in a
hashtable. The helper copies that hashtable and sets `ErrorAction = 'Stop'`.
Versions, destination paths, scope, prerelease, and other acquisition options
remain the caller's responsibility.

```powershell
. ./.build/Invoke-PSResourceAcquisition.ps1
Invoke-PSResourceAcquisition -Operation Install -Parameters @{
    Name = 'SqlServer'
    Version = '22.2.0'
    Scope = 'CurrentUser'
    Repository = 'PSGallery'
    TrustRepository = $true
    Confirm = $false
    PassThru = $true
}
```

Only successful acquisition output is returned; partial output from failed
attempts is discarded. On recovery, newly captured handled errors are removed
from an explicitly supplied caller `-ErrorVariable`, preserving entries that
preceded the call when append mode is used.

Keep assertions and subsequent actions outside the helper. It does not retry
tests, DSC configuration, SQL operations, `Install-DscExe`, or entire jobs.
Other dependency restore methods retain their existing behavior.

### Validation and limits

The unit tests in `tests/Unit/Build` inject transient and permanent failures
without contacting the Gallery. They exercise both acquisition operations,
the actual dependency restore calls, and all six installation callers. Caller
tests verify that recovery continues once and permanent failure prevents
subsequent assertions or actions. Run them with the repository's Pester
configuration, including `Should.DisableV5 = true`.

These tests demonstrate recovery from controlled eligible failures. They do
not establish a hosted CI recovery rate or measure time saved during outages.

## `Test-ShouldRunDscResourceIntegrationTests.ps1`

This script dynamically determines whether DSC resource integration tests
should run in Azure Pipelines.

### What the Script Does
<!-- markdownlint-disable-next-line MD013 -->
The [`Test-ShouldRunDscResourceIntegrationTests.ps1`](./Test-ShouldRunDscResourceIntegrationTests.ps1) script analyzes git
changes between two references and determines if DSC resource integration tests
need to run. It automatically discovers which public commands are used by DSC
resources and classes, then checks if any relevant files have been modified.

### How It Works

1. If the script finds no changed files, it selects the resource tests.
1. The script selects the resource tests if any file under
   `tests/Integration/Resources/` or the [shared discovery script][setup]
   at `tests/Integration/Pester.BeforeContainer.ps1` changed.
1. Otherwise, the script skips the resource tests if no files changed
   under **-SourcePath** (default `source/`).
1. For source changes, the script checks these files in order. It selects
   the tests as soon as it finds a match.
   - Resources in `source/DSCResources/` and classes in `source/Classes/`.
   - Public commands that the resources or classes use.
   - Private functions that those commands or resource classes use.

[setup]: ../tests/Integration/Pester.BeforeContainer.ps1

### Flow Diagram

The following diagram illustrates the decision flow of the script:

<!-- markdownlint-disable MD013 - Mermaid diagram has long lines -->
```mermaid
flowchart TD
    Start([Start Script]) --> Init[Initialize Parameters<br/>BaseBranch, CurrentBranch, UseMergeBase]
    Init --> GetChanges[Get Changed Files<br/>git diff between branches]

    GetChanges --> HasChanges{Any Changed<br/>Files?}
    HasChanges -->|No| RunTrue[Return TRUE<br/>Run integration tests]

    HasChanges -->|Yes| CheckTests{Resource Test Files or<br/>Shared Discovery Script Changed?}
    CheckTests -->|Yes| RunTrue
    CheckTests -->|No| CheckSource{Any Changes<br/>Under SourcePath?}
    CheckSource -->|No| Skip[Return FALSE<br/>Skip integration tests]

    CheckSource -->|Yes| Discover[Discover Public Commands<br/>Used by DSC Resources]
    Discover --> CheckDscRes{DSC Resources or<br/>Classes Changed?<br/>source/DSCResources/<br/>source/Classes/}
    CheckDscRes -->|Yes| RunTrue

    CheckDscRes -->|No| CheckPublic{Public Commands<br/>Used by DSC<br/>Resources Changed?<br/>source/Public/}
    CheckPublic -->|Yes| RunTrue

    CheckPublic -->|No| CheckPrivate{Private Functions<br/>Used by DSC-related<br/>Commands Changed?<br/>source/Private/}
    CheckPrivate -->|Yes| RunTrue

    CheckPrivate -->|No| Skip

    RunTrue --> End([End])
    Skip --> End

    style Start fill:#e1f5fe
    style End fill:#e8f5e8
    style RunTrue fill:#fff3e0
    style Skip fill:#f3e5f5
```
<!-- markdownlint-enable MD013 -->

### Parameters

| Parameter | Type | Default | Purpose |
|-----------|------|---------|---------|
| `BaseBranch` | String | `'origin/main'` | Base branch to compare against |
| `CurrentBranch` | String | `'HEAD'` | Current branch or commit to compare |
| `UseMergeBase` | Switch | `$false` | Use merge-base to compute diff base |

### Outputs

<!-- markdownlint-disable MD013 - Table with long descriptions -->
| Output | Type | Description |
|--------|------|-------------|
| Return value | Boolean | `$true` if a monitored file changed or the script found no changed files. Otherwise, `$false`. |
<!-- markdownlint-enable MD013 -->

### Usage

#### Azure Pipelines

The Azure Pipelines task sets an output variable that downstream stages can
use to conditionally run DSC resource integration tests. The script returns
a boolean value that the pipeline captures, e.g.:

<!-- markdownlint-disable MD013 -->
```yaml
- powershell: |
    $shouldRun = & ./.build/Test-ShouldRunDscResourceIntegrationTests.ps1 -BaseBranch $targetBranch -CurrentBranch HEAD -UseMergeBase
    Write-Host "##vso[task.setvariable variable=ShouldRunDscResourceIntegrationTests;isOutput=true]$shouldRun"
  displayName: 'Determine if DSC resource tests should run'
  name: determineShouldRun
```
<!-- markdownlint-enable MD013 -->

Downstream stages reference this output variable in a stage `condition:`
using the pattern:
<!-- markdownlint-disable MD013 -->
```yaml
condition: |
and(
   succeeded(),
   eq(lower(dependencies.stageName.outputs['jobName.taskName.ShouldRunDscResourceIntegrationTests']), 'true')
)
```
<!-- markdownlint-enable MD013 -->

#### Command Line

```powershell
# Basic usage (compares current HEAD with origin/main)
.build/Test-ShouldRunDscResourceIntegrationTests.ps1

# Custom branches
.build/Test-ShouldRunDscResourceIntegrationTests.ps1 -BaseBranch 'origin/dev' \
    -CurrentBranch 'feature-branch'
```
