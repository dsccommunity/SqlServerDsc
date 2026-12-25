---
description: Guidelines for Pester tests and shared setup and cleanup.
applyTo: "**/*.[Tt]ests.ps1,**/Pester.BeforeContainer.ps1,tests/[iI]ntegration/**/*.[Cc]ommon.ps1"
---

# Tests Guidelines

## Core Requirements

- Do not run _PSScriptAnalyzer_ on test files.
- All public commands and class-based resources must have integration tests
- Use Pester v6 syntax only
- Use Pester's built-in features for discovery, setup, execution, assertions
  and cleanup. Write custom logic only for behavior Pester does not provide.
- Keep test cases inside `Describe` blocks.
- Assertions only in `It` blocks
- Never test verbose messages, debug messages or parameter binding behavior
- Pass all mandatory parameters to avoid prompts

## Shared setup

- During the **Discovery phase**, _Pester_ loads the applicable
  `Pester.BeforeContainer.ps1` scripts from the project root down to the
  test file's folder. It runs their `BeforeDiscovery` blocks in that order,
  then runs the test file's own `BeforeDiscovery` blocks.
- During the **Run phase**, _Pester_ runs the shared `BeforeAll` blocks in
  the same order, then the test file's own `BeforeAll` blocks. After the
  tests, it runs the file's `AfterAll` blocks first, then the shared
  `AfterAll` blocks from the file's folder back up to the project root.

Keep setup and cleanup in the test file by default. A few repeated lines
are fine. Share a step when it makes tests easier to follow or keeps
repeated operations in the correct order.

1. For the first test, start with local setup. Create a shared script only
   for a known requirement of the suite or folder.
1. When adding or changing tests, read the applicable setup scripts in
   the order _Pester_ loads them. Reuse what they provide.
1. Before moving existing code, compare all affected files. Keep data,
   mocks, and variations specific to one file in that file. If sharing
   requires branching by file name, extract only the common steps.

Choose the scope of each shared step.

- Use `Pester.BeforeContainer.ps1` at the test suite root for steps that
  every test file in the suite needs.
- Use a folder's `Pester.BeforeContainer.ps1` only if **every test file in
  that folder and its subfolders** needs the step.
- If only some files need the step, check narrower folders. If none
  qualifies, keep the step local or extract complex repeated logic into
  a helper that only those files call.

Use the same top-level blocks in a test file and in shared setup.

- Use `BeforeDiscovery` for dependencies and data needed during discovery.
- Use `BeforeAll` for imports, stubs, and module defaults needed to run
  tests. Share module defaults only when all files use the same module.
- Use `AfterAll` to release temporary resources and restore previous
  values of environment variables and other state that outlives the file.

## Requirements

- Call the operation you want to verify in the `It` block.
- Keep results and assertions in same `It` block
- Put cleanup in `AfterAll` or `AfterEach`. If a step fails, attempt the
  remaining independent steps and report all failures. Use `try` and
  `finally` inside the cleanup block when a step must always run.
- Avoid unnecessary remove/recreate cycles

### Output from `It` blocks

Output from an `It` block goes into the test result's `StandardOutput`
property. Exporting the result can trigger property getters that need
resources the test has already released.

- Assign unused output from the command under test to `$null`, as in
  `$null = Get-Something`. If the test uses the output, save it in a
  variable or pass it to the next command in the pipeline.
- `Should-Throw` returns an `ErrorRecord`. If the test does not use the
  record, assign the entire assertion pipeline to `$null`, as in
  `$null = { Get-Something } | Should-Throw`.

## Naming

- Name each `Describe` block after the entity under test.
- `Context` descriptions start with 'When'
- `It` descriptions start with 'Should', must not contain 'when'
- Mock variables prefix: 'mock'

## Structure & Scope

- A test file can contain multiple `Describe` blocks. For example, when a
  script defines several functions, each function can have its own
  `Describe` block.
- Public commands: Never use `InModuleScope` (unless retrieving localized strings or creating an object using an internal class)
- Private functions/class resources: Always use `InModuleScope`
- Give each independent scenario its own `Context`. Set up its prerequisites
  in `BeforeAll` or `BeforeEach` so it can run without an earlier `It` block.
  Keep steps in order when the test covers a sequence of state changes.
- Use nested `Context` blocks for complex scenarios
- Mocking in `BeforeAll` (`BeforeEach` only when required)
- Setup/teardown in `BeforeAll`,`BeforeEach`/`AfterAll`,`AfterEach` close to usage
- Spacing between blocks, arrange, act, and assert for readability

## Syntax Rules
- PascalCase: `Describe`, `Context`, `It`, `Should`, `BeforeAll`, `BeforeEach`, `AfterAll`, `AfterEach`
- Use `Should-BeTrue` and `Should-BeFalse` for Boolean assertions
- Invoke commands directly when they are expected to succeed
- Never add an empty `-MockWith` block
- Omit `-MockWith` when returning `$null`
- Use the module defaults from `Pester.BeforeContainer.ps1` when available.
  Otherwise, set `$PSDefaultParameterValues` for `Mock:ModuleName`,
  `Should-Invoke:ModuleName`, `Should-NotInvoke:ModuleName`, and
  `InModuleScope:ModuleName`
- Omit `-ModuleName` parameter on Pester commands
- Never use `Mock` inside `InModuleScope`-block
- Never use `param()`-block inside `-MockWith` scriptblocks, parameters are auto-bound
- In `InModuleScope` tests, add `Set-StrictMode -Version 1.0` immediately before invoking the tested function

## Mock call counts

Check calls in the current `It` block. Never assert call counts across an
entire `Describe` or `Context`. Add **-ParameterFilter** when only some calls
match the scenario.

- For zero matching calls, use `Should-NotInvoke -CommandName <name>`.
  Never use `Should-Invoke -Times 0`.
- For one or more matching calls, use
  `Should-Invoke -CommandName <name> -Exactly -Times <n> -Scope It`,
  where `<n>` is the expected positive count.

## Data-Driven Tests (Test Cases)

When only the inputs or expected results vary, put those differences in
the case data. Use `It -ForEach` for one test or `Context -ForEach` for a
sequence of tests. Give scenarios with different steps separate contexts.

Define cases in a separate `BeforeDiscovery` block near the tests. Pester
binds each case property directly as `$PropertyName` without a `param()`
block. Use the scenario label only in test titles.

## Best Practices
- Cover all scenarios and code paths
- Use `BeforeEach` and `AfterEach` sparingly
- Use `$PSDefaultParameterValues` only for Pester commands (`Describe`,
  `Context`, `It`, `Mock`, `Should-Invoke`, `Should-NotInvoke`, `InModuleScope`)
