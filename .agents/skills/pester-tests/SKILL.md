---
name: pester-tests
description: >-
  Write or review Pester 6 helpers, shared setup in Pester.BeforeContainer.ps1,
  discovery, data-driven cases, assertions and cleanup.
---

# Pester tests

For each target path, use only the rules, templates and checks specified
by the applicable skills and instructions. Use existing tests to understand
current behavior, coverage and dependencies. Existing tests can contain
errors. Never infer test rules or expected behavior from them. Derive
expected behavior from the requirements and acceptance criteria.

Check which version of _Pester_ the project loads, how it selects tests
and which commands it allows. Use built-in _Pester_ features for discovery,
setup, execution, assertions and cleanup. Add custom logic only for behavior
that _Pester_ does not provide.

## Select safe tests before each run

Use the project's execution rules to determine which tests are safe in
the current environment. When verifying shared setup or helpers locally,
select only checks that leave the host and remote machines unchanged.

Before any baseline or verification run, check what the command runs,
including setup and teardown. Select safe test files explicitly if the
default command runs multiple suites. If you cannot isolate the safe tests,
use static analysis and report what you skipped and why.

## Test readability

Write tests that a contributor can understand and use as examples. Keep
the prerequisites, inputs, action, expected result and cleanup for each
scenario in the test file. Repeat code across files and contexts when it
helps the reader follow a scenario. This includes complete `It` blocks.

When you write or review a test, check whether a reader can tell what the
test creates, changes, verifies and removes from the file alone. Accept
duplication that makes this clear. Keep scenario setup in the test file
even when several files create the same objects.

Prioritize readability over the Don't Repeat Yourself (DRY) principle.
Repeat code, including entire `It` blocks, when that makes each scenario
easier to understand on its own. Keep the inputs, the call, and the
expected result together so the reader can see what differs between cases.

- Put test cases inside `Describe` blocks. Give each independent scenario
  its own `Context`. Set up its prerequisites in `BeforeAll` or `BeforeEach`
  so it can run without an earlier `It` block. Keep dependent steps in order
  when the scenario covers a sequence of state changes.
- Call the operation and check its result in the same `It` block. Put
  assertions only in `It` blocks. Supply all mandatory parameters to
  prevent prompts.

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

## Test helpers

When creating or reviewing a helper, ask whether users would perform the
same task interactively in production. If so, look for a public command
that performs it and call it from the tests. If the command is missing,
create it during implementation or report it during review.

Reserve helpers for test-specific work, such as creating synthetic test
data. Before creating a helper, search existing test files for similar code.
Check whether those tests need the same operation as the test you are
writing, even if they implement it differently.

Prefix the noun of each file-local or shared test helper with `Mock`,
as in `New-MockObjectData`. This prefix identifies a helper even
when it does not call the _Pester_ `Mock` command. Reserve the `CI` noun
prefix for commands that prepare agents, run suites or collect CI logs.

If only one test file needs a helper, define it inside that file, even
when several tests in the file use it.

Before creating a shared test helper, identify at least two distinct test
files that need the same operation now. The current file and one existing
file can meet this requirement. Extract only the implementation details
they share and call the helper from both files. Keep the scenario inputs,
action, expected results and assertions visible in each test file.

Test helpers run unattended in tests and CI. Omit `SupportsShouldProcess`,
`ConfirmImpact`, `ShouldProcess()`, `ShouldContinue()` and any **Force**
switch used only to bypass prompts. This applies to helpers defined in a
test file or a shared module. Pass **Force** or `-Confirm:$false` to the
commands they call when needed to prevent prompts.

## Shared setup

Read each applicable `Pester.BeforeContainer.ps1` from the project root
down to the test file's folder. Account for the imports, defaults and
cleanup that the test inherits.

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

Apply the [test helper criteria](#test-helpers) before sharing the
implementation of a step. Share module defaults only when all affected
files use the same module.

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
