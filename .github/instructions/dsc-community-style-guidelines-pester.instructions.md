---
description: Guidelines for writing and maintaining tests using Pester.
applyTo: "**/*.[Tt]ests.ps1"
---

# Tests Guidelines

## Core Requirements
- Do not run _PSScriptAnalyzer_ on test files.
- All public commands and class-based resources must have integration tests
- Use Pester v6 syntax only
- Keep test cases inside `Describe` blocks. For setup and cleanup that apply
  to the whole file, you can use a top-level `BeforeAll` for setup and a
  top-level `AfterAll` for cleanup.
- Assertions only in `It` blocks
- Never test verbose messages, debug messages or parameter binding behavior
- Pass all mandatory parameters to avoid prompts

## Requirements

- Tested entity must be called from within the `It` blocks
- Keep results and assertions in same `It` block
- Avoid try-catch-finally for cleanup, use `AfterAll` or `AfterEach`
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
- Each class method = separate `Context` block
- Each scenario = separate `Context` block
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
- Use the defaults from `Pester.BeforeContainer.ps1` when available.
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

## File Organization
- Class resources: `tests/Unit/Classes/{Name}.Tests.ps1`
- Public commands: `tests/Unit/Public/{Name}.Tests.ps1`
- Private functions: `tests/Unit/Private/{Name}.Tests.ps1`

## Data-Driven Tests (Test Cases)
- Define `-ForEach` variables in separate `BeforeDiscovery` (close to usage)
- `-ForEach` allowed on `Context` and `It` blocks
- Never add `param()` inside Pester blocks when using `-ForEach`
- Access test case properties directly: `$PropertyName`

## Best Practices
- Cover all scenarios and code paths
- Use `BeforeEach` and `AfterEach` sparingly
- Use `$PSDefaultParameterValues` only for Pester commands (`Describe`,
  `Context`, `It`, `Mock`, `Should-Invoke`, `Should-NotInvoke`, `InModuleScope`)
