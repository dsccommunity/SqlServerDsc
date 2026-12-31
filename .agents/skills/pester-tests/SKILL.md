---
name: pester-tests
description: >-
  Write or review self-contained Pester 6 tests, shared setup in
  Pester.BeforeContainer.ps1, discovery, data-driven cases, assertions,
  cleanup and CI test execution.
---

# Pester tests

For each target path, use only the rules, templates and checks specified
by the applicable skills and instructions. Use existing tests to understand
current behavior, coverage and dependencies. Existing tests can contain
errors. Never infer test rules or expected behavior from them. Derive
expected behavior from the requirements and acceptance criteria.

## Use the project test runner

Identify the project's test command for the suite and environment. Check
which version of _Pester_ it loads and how it selects tests. Pass paths,
tags and other supported options directly to that command. Leave discovery,
execution, failure handling and result files to the runner.

Never build a separate runner or bootstrap script, even for one suite.
For example, if the runner continues after a failure, keep that behavior.
Do not loop over files to stop at the first failure. Report any requirement
that the project runner cannot meet.

## Select safe tests before each run

Use the project's execution rules to determine which tests are safe in
the current environment. For local verification, select only checks that
leave the host and remote machines unchanged.

Before any baseline or verification run, check what the command runs,
including setup and teardown. Select safe test files explicitly if the
default command runs multiple suites. If you cannot isolate the safe tests,
use static analysis and report what you skipped and why.

## Test readability

Prioritize readability over the Don't Repeat Yourself (DRY) principle.
Write test logic inline. Use built-in _Pester_ features, inherited setup
and existing commands. Keep each scenario self-contained.

Write tests that contributors can use as examples. Keep scenario setup
and cleanup in each test file, even when several files create the same
objects. Repeat code across contexts or files, including complete `It`
blocks, when that makes each scenario easier to follow on its own.

When you write or review a test, check each scenario using only the test
file. Can you identify its prerequisites and tell what it creates, changes,
verifies and removes? Accept duplication that makes this clear.

- Put test cases inside `Describe` blocks. Give each independent scenario
  its own `Context`. Set up its prerequisites in `BeforeAll` or `BeforeEach`
  so it can run without an earlier `It` block. Keep dependent steps in order
  when the scenario covers a sequence of state changes.
- Call the operation under test directly in `It`. Keep the inputs, call
  and expected result together so readers can see what differs between
  cases. Handle the result and check it in the same block. Put assertions
  only in `It` blocks. Supply all mandatory parameters to prevent prompts.

Propose a local or shared test helper only if it makes each affected
scenario easier to follow. **Repetition alone is insufficient.** Keep
the code inline if it is as clear or clearer, regardless of how many
files repeat it.

For each new test helper, [show the user the proposal][approval] and wait
for explicit approval before creating it. After approval, or when working
on an existing helper, follow the [implementation guidance][implementation].

[approval]: references/test-helpers.md#propose-a-new-test-helper
[implementation]: references/test-helpers.md#implement-or-review-a-test-helper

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

## Shared setup

Read each applicable `Pester.BeforeContainer.ps1` from the project root
down to the test file's folder. Use the imports, defaults and cleanup
the test inherits. Add only missing steps in the narrowest applicable
_Pester_ block. Keep the normal module load and session unless the
behavior under test requires a separate session.

- During discovery, _Pester_ loads the shared scripts and runs their
  `BeforeDiscovery` blocks in that order, then runs the test file's
  `BeforeDiscovery` blocks.
- During the run, _Pester_ runs the shared `BeforeAll` blocks in
  the same order, then the test file's own `BeforeAll` blocks. After the
  tests, it runs the file's `AfterAll` blocks first, then the shared
  `AfterAll` blocks from the file's folder back up to the project root.

### Decide what belongs in `Pester.BeforeContainer.ps1`

Keep scenario setup and cleanup in each test file. Share only test
infrastructure such as imports, stub types and _Pester_ defaults.

1. If the entire test suite needs the step, put it in
   `tests/Pester.BeforeContainer.ps1`.
1. Otherwise, check each affected folder. Use its `Pester.BeforeContainer.ps1`
   only if **every test file in that folder and its subfolders** needs
   the step. For example, `tests/Unit/Pester.BeforeContainer.ps1` applies
   to all unit tests.
1. If only some files need the step, repeat it in those test files.

Share module defaults only when all affected files use the same module.

Keep file-specific data, mocks, and cleanup in the test file. For example,
each MOF resource test imports its own resource and sets its module defaults.

### When to run the step

Use the same top-level blocks in test files and shared setup.

- Use `BeforeDiscovery` for dependencies and data needed during discovery.
- Use `BeforeAll` for imports, stubs and module defaults needed at run time.
- Use `AfterAll` to remove temporary modules, release resources and restore
  environment variables and other state that outlives the file.
  The per-file copy of `$PSDefaultParameterValues` needs no cleanup.

In the test file, keep setup and cleanup close to the tests that use them.
Use `BeforeEach` and `AfterEach` only when each test needs fresh state.

- Group cleanup for the same scope in one `AfterAll` or `AfterEach` block.
  If a step fails, attempt the remaining independent steps and report all
  failures.
- Avoid unnecessary remove/recreate cycles

## Data-Driven Tests (Test Cases)

When only the inputs or expected results vary, use case data if it makes
the differences easier to see. Use `It -ForEach` for one test or
`Context -ForEach` for a sequence of tests. Give scenarios with different
steps separate contexts.

Define cases in a separate `BeforeDiscovery` block near the tests. Pester
binds each case property directly as `$PropertyName` without a `param()`
block. Use the scenario label only in test titles.

## Assertions

If you expect success, call the command directly. Choose the simplest
built-in _Pester_ assertion that detects the defect.

For `Should-HaveType`, always use **-Actual** and **-Expected**. Passing
the value directly preserves its type even if it becomes a collection.

| Scenario | Preferred assertion |
| --- | --- |
| A Boolean must be true or false | `Should-BeTrue` or `Should-BeFalse` |
| A value must be `$null` | `Should-BeNull` |
| A value must exist | `Should-NotBeNull` |
| Every item must satisfy a condition | `Should-All` |
| At least one item must match | `Should-Any` |
| Several properties must exist | `Should-ContainCollection -IgnoreOrder` |

Keep collection assertions flat when practical. To check a condition
across items in an `It` block, prefer `Should-All` or `Should-Any` over a
`foreach` loop. Use a filter that returns a Boolean value.

Check the expected count when missing or additional results matter.
For example, `Should-ContainCollection -IgnoreOrder` checks that the
required property names are present but allows extra names.
