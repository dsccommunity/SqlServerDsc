# Requirements

## Instruction selection

Before working on files, run
`pwsh -File .github/scripts/Get-ApplicableInstruction.ps1` from the repository
root once per session. Reuse the map until the instruction files change.
If the helper is unavailable, use `applyTo` in
`.github/instructions/*.instructions.md` and split at commas outside braces.

Before creating, changing, reviewing or testing a file, match its entire
repository-relative path against the glob patterns in the map. `*` stays
within one path segment. `**/` matches zero or more directories. A standalone
`**` matches every file. If a match is unclear, pass the paths to the helper.

Read up to three instruction files per tool response. Use a separate tool
call for each batch, with no other output. If a response is truncated, read
the missing sections before proceeding. Reuse instructions already read.
Follow all matching instructions. _SqlServerDsc_ rules take precedence over
general project rules.

## Unit test scope

When you write, update, or review unit tests or their acceptance criteria,
call the skill tool with "pester-unit-tests".

## Integration test scope

When you write, update, or review integration test acceptance criteria,
call the skill tool with `pester-integration-tests`. For class-based
resources, also call `dscv3-integration-tests`. If the resource supports
export, include its checks for filters and credential-free output.

## Issue tracker

Issues (tickets) are tracked as GitHub issues in repository `dsccommunity/SqlServerDsc`.
