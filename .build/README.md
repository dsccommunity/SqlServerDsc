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

Exhausted downloads fail the acquisition test or setup. Dependent suites skip
before setup, using media-specific failure state shared by the ordered Pester
files. SQL ISO failure also skips mounting in the prerequisite file. Other test
failures keep Pester's normal behavior so independent errors remain visible.
Run these suites sequentially, in the pipeline order; each job starts with a
fresh helper module in its first prerequisite suite.

`tests/Unit/IntegrationMediaDependency.Tests.ps1` runs controlled execution
fixtures in isolated PowerShell processes as part of the existing unit suite.
They use the real retry helper and integration skip expressions. Checks cover
three exhausted attempts, skipped dependent setup/mounting, independent work,
cleanup and the valid path. No SQL instance or external download is required.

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
