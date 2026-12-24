---
name: pester-unit-tests
description: >-
  Write or review acceptance criteria for Pester unit tests, review test
  coverage and assertions, write or update tests, fix style, or change
  shared setup in Pester.BeforeContainer.ps1.
---

# Pester unit tests

## Unit test scope

Cover each distinct code path. For each test and assertion, ask which
defect in the code under test would go undetected without it. Keep checks
that verify a required return value, error, or side effect. Omit redundant
checks and checks that exercise only _PowerShell_, _Pester_, or a dependency.

For example, after an error the command may need to process the next input.
Check that decision. Skip checks that only confirm that _PowerShell_ runs
the caller's next statement.

Use unit tests to verify which operations the code requests or skips.
Use integration tests to verify actual changes to external systems.

## Prefer built-in Pester commands

Choose the simplest built-in _Pester_ command that detects the defect.
Add custom logic only for behavior that the command cannot verify.

- If you expect success, call the command directly.
- For mocked commands, use `Should-Invoke` or `Should-NotInvoke`.
  For .NET methods, use a counter on each stub object.

### Error handling

Choose the assertion by what the command must do after an error.

- **Stop by default.** Use `Should-Throw -AllowNonTerminatingError`.
  This lets the script block continue past non-terminating errors.
  Only a terminating error satisfies the assertion.
- **Stop at the caller's request.** Pass **-ErrorAction** `Stop` to the
  command and use `Should-Throw`. Verify that it skips later inputs.
- **Continue after reporting an error.** Pass **-ErrorAction** `Continue`
  to the command because the test runner can set `$ErrorActionPreference`
  to `Stop`. Capture errors and output together with
  `$mockResult = @(Get-Example -ErrorAction 'Continue' 2>&1)`. When order
  matters, check the count and each record in sequence. For example, if
  the second input fails, check the first result, the error, and the
  third result.
  Use `Should-HaveType ([System.Management.Automation.ErrorRecord])` and
  check the expected error details.

Assign the result of `Should-Throw` to `$null` unless you need the error
record. If _PowerShell_ wraps the exception, inspect the cause on that
record. To verify output before termination, collect it inside the block.

## Acceptance criteria

1. Read the requirement and identify each decision the code must make.
1. For a DSC resource, read the implementation instructions for its
   resource type. Define the expected behavior of Get, Test, and Set
   independently. For each prerequisite, cover confirmed absence, a
   failed read, and the case where another resource creates it before Set.
1. For each outcome, state the condition, expected result, and operations
   the code must perform or skip. Leave test tools and helpers to the
   test author.
   For example, “If validation fails, report the error and skip the write.”

For a criteria-only task, stop here. The remaining steps apply to test files.

## Select safe tests before each run

Run only unit tests and other checks that leave the host and remote machines
unchanged. Never run integration tests. They can install software, change
configuration, or restart services.

Before any baseline or verification run, check what the command runs,
including setup and teardown. Select safe test files explicitly if the
default command runs multiple suites. If you cannot isolate the safe tests,
use static analysis and report what you skipped and why.

## Find and follow the repository instructions

1. Read the repository's contributor and agent guidance. Follow its pointers
   to the coding standards, test templates, and build and test commands.
1. Identify the target test path. For a new file, use the repository's file
   layout rules to choose the path before writing the test.
1. Find and read all instructions that apply to that path. Check general
   rules, directory-specific guidance, and file patterns. Include applicable
   PowerShell, Pester, and unit test instructions. Repeat for each file you
   touch.
1. Read each `Pester.BeforeContainer.ps1` from `tests/` down to the test
   file's folder. Account for shared imports, defaults, and cleanup when
   you review or change a test header.
1. Derive style requirements from the applicable instructions, designated
   templates, and configured checks. Use the repository's precedence rules
   to resolve conflicts.
1. Use existing tests to understand behavior, coverage, and dependencies.
   Never infer a style rule from a pattern, even if every test uses it.
   Where guidance is silent, leave existing style alone. For new code,
   choose a clear form compatible with the project's Pester version and
   treat it as a choice, not a repository requirement.

## Test variable names

Prefix variables you create in unit tests with `mock`, even when the
test uses no `Mock` command. This reduces the risk of a name collision
with a variable in the code under test or in _Pester_.

Use names such as `$mockCommandName` and `$script:mockCallCount`. For
**-ForEach** data, use keys such as `MockExpectedParameters` because
_Pester_ exposes each key as a variable. Keep the original names of
variables supplied by _PowerShell_ or _Pester_ and of parameters bound
by the mocked command. For example, in a **-ParameterFilter** block,
compare `$Name` with `$mockExpectedName`.

## Test readability

Prioritize readability over the Don't Repeat Yourself (DRY) principle.
Repeat code, including entire `It` blocks, when that makes each scenario
easier to understand on its own. Keep the inputs, the call, and the
expected result together so the reader can see what differs between cases.

## Command metadata tests

When writing or reviewing tests, use the applicable templates.

- [Parameter sets](references/parameter-sets.md) covers the set count,
  syntax, default set, and pipeline input by value.
- [Command attributes](references/command-attributes.md) covers
  `ConfirmImpact`, `ValidateSet`, `ValidateRange`, and `OutputType`
  for the whole command or for specific parameter sets.

## Decide what belongs in `Pester.BeforeContainer.ps1`

Keep setup and cleanup in the test file by default.
Share a step when it makes the tests easier to follow or keeps
repeated operations in the correct order. If sharing would require switches
or branches for individual files, keep those differences in the test files.

Choose where to put the shared code based on which files need it.

1. If the entire test suite needs the step, put it in
   `tests/Pester.BeforeContainer.ps1`.
1. Otherwise, check each affected folder. Use its `Pester.BeforeContainer.ps1`
   only if **every test file in that folder and its subfolders** needs
   the step. For example, `tests/Unit/Pester.BeforeContainer.ps1` applies
   to all unit tests.
1. If only some files need the step, check each affected subfolder. If no
   folder qualifies, put complex repeated logic in a shared test helper
   and call it only from the files that need it.

Choose the block according to when the step runs.

- Use `BeforeDiscovery` for dependencies needed during discovery.
- Use `BeforeAll` for shared imports, stubs, and module defaults.
- Use `AfterAll` to restore shared state and remove temporary modules.
  The per-file copy of `$PSDefaultParameterValues` needs no cleanup.

Keep file-specific data, mocks, and cleanup in the test file. For example,
each MOF resource test imports its own resource and sets its module defaults.

## Review tests without editing

Leave files and the Git index unchanged. Run the [static checks](#static-checks)
first. Inspect the reported lines and the rules that need judgment.

Compare the code paths with the cases and apply the
[unit test scope](#unit-test-scope) to assertions, including those in helpers.
Report missing cases and unnecessary checks separately from style issues.
For a style change, also report any change to what passes.

For each custom assertion, helper, counter, or error handler, identify
what a [built-in Pester command](#prefer-built-in-pester-commands) would
miss. Recommend the built-in command if it detects the same defects.

Apply the [test readability](#test-readability) guidance to repeated code.
Accept duplication that keeps scenarios self-contained. Recommend a helper
only if you can explain what it makes easier to read or maintain.

Give the rule, line numbers, and recommended correction for each confirmed
issue. Group repeated findings. State which checks ran and which you
skipped. A static review does not establish that the tests pass. If the
user also requests a test run, follow the safe test procedure above.

## Static checks

Use the [Pester style checker](scripts/Measure-PesterCallCount.ps1) once
per file from the repository root. It parses the file without running it
and needs no build or module imports. Do not run _PSScriptAnalyzer_ on
test files. Supply **-TestedCommand** for commands the file and `Describe`
names do not identify.

```powershell
$report = ./.agents/skills/pester-unit-tests/scripts/Measure-PesterCallCount.ps1 -Path $path
$report.Summary | Format-List
```

- Use `$report.Findings` for individual messages. Confirm each `Review`
  item before calling it a violation. For `LocalizedMessage`, compare
  literal `Should-Throw` expectations with the resource strings and mock
  inputs. Trace computed messages and assertions on caught errors manually.
- For `ManualErrorHandling`, check what the `catch` block does. Preserve
  checks on earlier output and on operations the command must skip.
- Inspect dynamic calls, splats, class methods, scenario boundaries, and
  setup and cleanup that the static checks cannot verify.

## Write new tests or add cases

1. Compare the code under test and the existing cases with the requirements.
   If the expected behavior is unclear, review the
   [acceptance criteria](#acceptance-criteria) first.
1. Choose inputs and expected results for each missing scenario. Include
   failure and no-op paths where relevant. Identify dependencies to isolate
   and the module that resolves each dependency.
1. Apply the documented rules for setup, test structure, mocks, assertions,
   and cleanup. Check existing setup against those rules before reusing it.
   Keep unrelated cases intact.
1. Try [built-in Pester commands](#prefer-built-in-pester-commands) with
   the existing mocks or stubs before you write a helper.
1. Check arguments and call counts when they affect the required behavior.
   For example, if validation fails, check the error and verify that
   the `Save()` call count is `0`.

## Bring existing tests up to repository style

1. Before editing, record each case, its parent block, inputs, and tags.
   Run the selected safe tests and record the results, including skips.
1. Compare the file with each applicable rule. Apply style fixes that
   preserve behavior. Keep each `It` in its original order and parent block.
   Preserve setup timing, mock behavior, filters, assertions, and data sets.
   Keep repeated tests separate unless the user requests restructuring.
1. Verify effective defaults before making them explicit. If compliance
   would change what passes, report the rule, location, and effect separately.
   Apply that change only if requested. If a test exposes a product defect,
   report it and leave production code unchanged during test-only work.

## Verify the result

- Check the diff against the applicable instructions. For style changes,
  match each original case to its edited case. Equal totals can hide a
  missing test replaced by a new one.
- Run the [static checks](#static-checks) on each edited test file.
  For zero calls, use `Should-NotInvoke` and preserve the filter
  and effective scope. In _Pester_ 6, adding **-Exactly** to **-Times** `1`
  rejects extra calls.
- Use the repository's commands to run the selected safe checks. Confirm
  that the intended cases ran. Report failures, skipped cases, unresolved
  differences from the instructions, and any checks you could not run.
