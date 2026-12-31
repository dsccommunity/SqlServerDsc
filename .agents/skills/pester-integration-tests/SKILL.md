---
name: pester-integration-tests
description: >-
  Write or review Pester integration tests and their acceptance criteria
  for operations that use real dependencies.
---

# Pester integration tests

## Define the expected behavior

Use the requirements to identify the operation and the real dependency
it exercises. Cover all scenarios and code paths. For each scenario,
specify the initial state, action, observable result or error, and what
must remain unchanged.

For acceptance criteria alone, stop here. For test files, call the skill
tool with `pester-tests` for safe test selection, discovery, setup,
assertions and cleanup.

## Select the environment

Read the project's execution rules before running any setup or tests.
Identify the target, required versions, permissions, credentials and
prerequisites. Check what discovery, setup and teardown can change.
Run only in an authorized test environment. If the project requires CI,
verify test selection and report local checks separately from CI results.

Exercise the installed resource against real objects in CI only.
Use `Get-ComputerName` for the CI host name where that helper is available.

## Plan how the test gets credentials

Before writing or changing the pipeline or the test, decide how to supply
each credential and any other sensitive input.

Check the project's integration test and CI documentation for well-known
public credentials. Treat credentials explicitly published for use in an
isolated test environment as public. Finding a credential in source code
or logs alone does not establish that it is public.

If you cannot tell whether an input is public or confidential, ask the
user and wait for an answer before creating credentials or implementing
the pipeline or test.

- Use well-known public credentials for accounts that CI creates in the
  isolated test environment. These credentials can appear in assertion
  failures, logs and test output without redaction.
- Store confidential credentials and other confidential inputs as pipeline
  secrets. Reference secrets by name only in the pipeline definition.
  Design the test so their values stay out of assertion failures, logs
  and test output.

## Exercise real dependencies

Use real services and objects. Never use mocks in integration tests.

Keep dependent steps in order within one scenario. Independent scenarios
must run without an earlier scenario.

1. Isolate each scenario from concurrent runs and previous failures.
   Use unique names for temporary objects. Record the original state of
   any existing object the test must change. Plan cleanup before the first
   change, including recovery from partial setup and failed assertions.
1. Establish an initial state that makes a missed change visible. For a
   read, include a distinguishable nonmatching object when a filter
   could return too much. For a lifecycle test, use the same object
   throughout the sequence.
1. Pass `-Force` where applicable to prevent prompts. Use
   `-ErrorAction 'Stop'` where supported so failures surface immediately.
1. Verify the effect through an independent read when possible. Check
   identity as well as state. For delayed changes, poll for the expected
   state with a timeout and report the last safe observation on failure.
1. For an expected error, check the specific failure and any state the
   operation must preserve.

   For expected terminating _PowerShell_ errors, use `Should-Throw`.
   Verify the specific failure using a stable error identifier or exception
   type. Never match exception message text with **-ExceptionMessage** or
   by comparing the message directly. The text can vary by environment.
1. Remove only objects the test created, in reverse dependency order.
   Restore the original state of existing objects and check for leftover
   changes.

## Verify test selection and results

Trace the CI job to the [project test runner][runner]. Flag any helper
or pipeline step that replaces it. Check that the job supplies the
environment and test selection, and that the tests establish and verify
the scenario state.

For automatic discovery, check each new file's path and name against
the discovery rules. For an explicit file list, add each missing path
after the tests it depends on. Check that the job's path and tag filters
select every intended case.

When results are available, check which cases ran, failed or were skipped
and whether cleanup succeeded. Report missing coverage and any results
you could not verify.

[runner]: ../pester-tests/SKILL.md#use-the-project-test-runner
