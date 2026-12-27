---
name: pester-tests
description: >-
  Write or review shared Pester 6 setup, discovery, data-driven cases,
  assertions and cleanup for PowerShell tests.
---

# Pester tests

Follow only the applicable skills and instructions for each target path.
Existing tests can be wrong. Never infer test rules or expected behavior
from them. Use only the templates and checks that the skills or
instructions specify.

Check which version of _Pester_ the project loads, how it selects tests
and which commands it allows.

## Keep each scenario readable

Put each `It` in a `Describe`. Give independent scenarios separate
`Context` blocks. Keep the prerequisites, inputs, action, expected result
and cleanup visible in the test file. Repeat setup or an entire `It` when
that makes the difference between cases easier to see.

Call the operation and check its result in the same `It`. Put assertions
only in `It` blocks. Supply mandatory parameters so the test cannot prompt.
Use _Pester_ commands for discovery, setup, execution, assertions and
cleanup. Add custom logic only for behavior they cannot verify.

## Discovery and setup

Read the applicable `Pester.BeforeContainer.ps1` files from the project
root down to the test folder. During discovery, _Pester_ runs their
`BeforeDiscovery` blocks in that order, then the test file's blocks.
During the run, it uses the same order for `BeforeAll` and the reverse
order for `AfterAll`, starting with the test file.

- Use `BeforeDiscovery` for dependencies and case data needed to discover
  tests. Use `BeforeAll` for imports, defaults and setup needed at run time.
- Put shared imports, stub types and module defaults in a folder's
  `Pester.BeforeContainer.ps1` only if every test file in that folder
  and its subfolders needs them. Share module defaults only for the same
  module. Keep scenario setup and cleanup in each test file.
- Use `BeforeEach` and `AfterEach` only when each test needs a fresh state.
  Keep setup and cleanup close to the tests that use them.
- Group cleanup for each scope in one `AfterAll` or `AfterEach`. Restore
  environment variables and other persistent state. Release resources.
  If a step fails, attempt the remaining independent steps and report
  all failures.

## Data-driven tests

When only inputs or expected results vary, use case data if it makes
the differences clearer. Use `It -ForEach` for one test or
`Context -ForEach` for a sequence. Give cases with different steps
separate contexts.

Define the cases in a separate `BeforeDiscovery` near the tests.
_Pester_ binds each case property as `$PropertyName` without a `param()`
block. Use the scenario label only in test titles.

## Assertions

Call the command directly when you expect success. Choose the simplest
built-in assertion that detects the defect.

| Scenario | Preferred assertion |
| --- | --- |
| A Boolean must be true or false | `Should-BeTrue` or `Should-BeFalse` |
| A value must be `$null` | `Should-BeNull` |
| A value must exist | `Should-NotBeNull` |
| Every item must satisfy a condition | `Should-All` |
| At least one item must match | `Should-Any` |
| Several properties must exist | `Should-ContainCollection -IgnoreOrder` |

For `Should-HaveType`, always use **-Actual** and **-Expected**. Passing
the value directly preserves its type even if it becomes a collection.

Keep collection assertions flat when practical. To check a condition
across items in an `It` block, prefer `Should-All` or `Should-Any` over a
`foreach` loop. Use a filter that returns a Boolean value.

Check the expected count when missing or additional results matter.
For example, `Should-ContainCollection -IgnoreOrder` checks that the
required property names are present but allows extra names.

## Output from `It` blocks

_Pester_ stores output in the test result's `StandardOutput` property.
Exporting the result can trigger property getters that need resources
the test has already released.

Save output you need in a variable or pass it to the next command in
the pipeline. Assign unused output to `$null`. This includes the
`ErrorRecord` from `Should-Throw`. For example, use
`$null = { Get-Something } | Should-Throw` if you do not inspect the error.
