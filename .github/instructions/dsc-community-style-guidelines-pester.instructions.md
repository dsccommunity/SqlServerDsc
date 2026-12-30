---
description: Guidelines for Pester tests, helpers, shared setup and cleanup.
applyTo: "**/*.[Tt]ests.ps1,**/Pester.BeforeContainer.ps1,**/TestHelpers/*.psm1"
---

# Tests Guidelines

For `Pester.BeforeContainer.ps1`, test helpers, QA tests and any other
files without a specialized test skill, call the skill tool with
`pester-tests`. The unit and integration test skills call it for their
test files.

## Core Requirements

- Do not run _PSScriptAnalyzer_ on test files.
- All public commands and class-based resources must have integration tests
- Use Pester v6 syntax only
- Never test verbose messages, debug messages or parameter binding behavior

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

For tests that use mocks, apply the [mock call count rules][counts].

[counts]: ../../.agents/skills/pester-unit-tests/SKILL.md#mock-call-counts

## Best Practices
- Cover all scenarios and code paths
- Use `BeforeEach` and `AfterEach` sparingly
- Use `$PSDefaultParameterValues` only for Pester commands (`Describe`,
  `Context`, `It`, `Mock`, `Should-Invoke`, `Should-NotInvoke`, `InModuleScope`)
