# .build scripts

Documentation for the SqlServerDsc module build and pipeline scripts.

## Integration media downloads

SQL and Reporting Services prerequisites download media with at most three
attempts and 5/10-second delays for recognized transient HTTP or transport
errors. Each
request uses 300-second connection/read timeout settings; these are not a hard
end-to-end download deadline. Responses stream to disk with an 80 KiB buffer,
so an ISO does not need to fit in memory. Failed partial files are removed.
Only a completed download replaces the media path. A response with an advertised
content length must contain that number of bytes before publication. Permanent and
unclassified errors fail without retry. A server `Retry-After` delay can extend
backoff up to 60 seconds; longer delays fail without another request.
Installer execution and encryption-key operations are not retried.

Both command prerequisites and resource setup use
`tests/TestHelpers/IntegrationMediaDownload.psm1`. It returns the completed
file for later mount/installation steps. The public media-download command's
own integration tests still exercise that command directly.
The independent suite is in `tests/Integration/Commands/Independent/`.
Its `#pester:no-inherit` hook reuses the command bootstrap without inheriting
prerequisite acquisition. A failed prerequisite cannot block its own downloads.

The shared `tests/Integration/Pester.BeforeContainer.ps1` hook acquires media
in `BeforeDiscovery`, using `TEST_CONFIGURATION` to select the version. The
Reporting Services resource setup requests its installer in `BeforeDiscovery`
because its SQL categories are also used by jobs that do not need that installer.
Prerequisite tests verify the files and mount the ISO during normal execution.
Acquisition shares the selected paths through `IsoImagePath` and
`ReportingServicesMediaPath`. Command tests use these paths, including resource
JSON overrides, instead of reconstructing default file locations. Resource-led
Reporting Services discovery also sets the installer path for later commands.

Completed files are reused when the hook runs for the next container. An
exhausted transfer fails discovery before runtime setup. The helper retains
that terminal error for the configuration, so later containers fail immediately
without repeating the download attempts. No per-suite skip declarations or
global first-failure policy are required. Unrelated runtime failures keep
Pester's normal behavior. Keep the existing sequential pipeline file order.

`tests/Unit/IntegrationMediaDependency.Tests.ps1` runs controlled execution
fixtures in isolated PowerShell processes as part of the existing unit suite.
They use the real shared discovery hook and retry helper. Checks cover three
exhausted attempts, no runtime setup after discovery errors, no additional
requests in later containers, ordinary failure/cleanup and the valid path.
No SQL instance or external download is required.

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
