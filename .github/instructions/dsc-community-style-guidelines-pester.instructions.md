---
description: Guidelines for Pester tests and shared setup and cleanup.
applyTo: "**/*.[Tt]ests.ps1,**/Pester.BeforeContainer.ps1"
---

# DSC community Pester conventions

Use _Pester_ 6 syntax. For shared setup and tests outside the unit and
integration suites, invoke `pester-tests` directly. The unit and
integration test skills invoke it for their test files.

## Test coverage

- Add integration tests for all public commands and DSC resources.
- Cover all scenarios and code paths.
- Never test verbose messages, debug messages or parameter binding behavior.
- Do not run _PSScriptAnalyzer_ on test files.

## Naming and structure

- Use PascalCase for _Pester_ commands.
- Name each `Describe` after the entity under test. A file can contain
  multiple `Describe` blocks.
- Start `Context` descriptions with `When`. Nest contexts for complex
  scenarios.
- Start `It` descriptions with `Should` and omit `when`.
- Prefix mock variable names with `mock`.
- Separate blocks and the arrange, act and assert steps with blank lines.

## Module scope and mocks

- Test public commands outside `InModuleScope`. Use it only to retrieve
  localized strings or create an object from an internal class.
- Test private functions and class resources inside `InModuleScope`.
  Add `Set-StrictMode -Version 1.0` immediately before the call there.
- Use `$PSDefaultParameterValues` only for _Pester_ commands.
  Use module defaults from `Pester.BeforeContainer.ps1` when available.
  Otherwise, set defaults for `Mock:ModuleName`, `Should-Invoke:ModuleName`,
  `Should-NotInvoke:ModuleName` and `InModuleScope:ModuleName`.
  Omit **-ModuleName** on individual _Pester_ commands.
- Define mocks outside `InModuleScope` in `BeforeAll`. Use `BeforeEach`
  only when required.
- Omit **-MockWith** for a mock that returns `$null`. Never supply an
  empty block. _Pester_ binds the mocked command's parameters
  automatically. Omit the `param()` block in **-MockWith**.
