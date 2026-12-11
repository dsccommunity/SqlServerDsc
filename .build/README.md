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

Dot-source the helper and pass the existing acquisition parameters in a
hashtable; see the examples in its comment-based help. It copies the hashtable,
sets `ErrorAction = 'Stop'`, and returns only successful acquisition output.
Partial output from failed attempts is discarded. Other options are forwarded.

Keep assertions and subsequent actions outside retries. The helper does not retry
tests, DSC configuration, SQL operations, `Install-DscExe`, or entire jobs.
Other dependency restore methods retain their existing behavior.

Tests in `tests/Unit/Build` inject failures into both operations and the actual
callers without contacting the Gallery. They use the repository's Pester
configuration with `Should.DisableV5 = true`. Hosted recovery rates and time
savings remain unmeasured.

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

The script performs an optimized analysis by checking for changes in this order:

1. **Early Source Check**: First checks if any files under the configured
   source path (`-SourcePath`, default `source/`) have changed
   - If no source changes, skips integration tests immediately
1. **DSC Resources**: Files under `source/DSCResources/`
1. **Classes**: Files under `source/Classes/`
1. **Public Commands**: Commands that are actually used by DSC resources or
   classes (dynamically discovered)
1. **Private Functions**: Functions used by the monitored public commands or
   class-based DSC resources
1. **Integration Tests**: DSC resource integration test files under
   `tests/Integration/Resources/`

### Flow Diagram

The following diagram illustrates the decision flow of the script:

<!-- markdownlint-disable MD013 - Mermaid diagram has long lines -->
```mermaid
flowchart TD
    Start([Start Script]) --> Init[Initialize Parameters<br/>BaseBranch, CurrentBranch, UseMergeBase]
    Init --> GetChanges[Get Changed Files<br/>git diff between branches]

    GetChanges --> HasChanges{Any Changed<br/>Files?}
    HasChanges -->|No| RunTrue[Return TRUE<br/>Run integration tests]

    HasChanges -->|Yes| CheckSource{Any Changes<br/>Under SourcePath?}
    CheckSource -->|No| Skip[Return FALSE<br/>Skip integration tests]

    CheckSource -->|Yes| Discover[Discover Public Commands<br/>Used by DSC Resources]
    Discover --> CheckDscRes{DSC Resources or<br/>Classes Changed?<br/>source/DSCResources/<br/>source/Classes/}
    CheckDscRes -->|Yes| RunTrue

    CheckDscRes -->|No| CheckPublic{Public Commands<br/>Used by DSC<br/>Resources Changed?<br/>source/Public/}
    CheckPublic -->|Yes| RunTrue

    CheckPublic -->|No| CheckPrivate{Private Functions<br/>Used by DSC-related<br/>Commands Changed?<br/>source/Private/}
    CheckPrivate -->|Yes| RunTrue

    CheckPrivate -->|No| CheckTests{Integration Test<br/>Files Changed?<br/>tests/Integration/Resources/}
    CheckTests -->|Yes| RunTrue

    CheckTests -->|No| Skip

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
| Return value | Boolean | `$true` when the monitored categories have relevant changes between the specified refs, `$false` when no such changes are detected |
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
