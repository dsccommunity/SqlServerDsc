---
name: pester-integration-tests
description: >-
  Define acceptance criteria, write or review Pester integration tests
  that verify observable behavior against real dependencies.
---

# Pester integration tests

## Define the expected behavior

Identify the operation, the real dependency it exercises and the
observable result. For each scenario, specify the initial state, action
and expected state or error. Identify what must remain unchanged.

For acceptance criteria alone, stop here. For test files, invoke the
`pester-tests` skill for discovery, setup, assertions and cleanup.

## Select the environment

Read the project's execution rules before running any setup or tests.
Identify the target, required versions, permissions, credentials and
prerequisites. Check what discovery, setup and teardown can change.
Run only in an authorized test environment. If the project requires CI,
verify test selection and report local checks separately from CI results.

## Exercise real dependencies

1. Use real services and objects without mocks. Keep credentials and
   sensitive values out of assertion failures, logs and test output.
1. Isolate each scenario from concurrent runs and previous failures.
   Use unique names for temporary objects. Record the original state of
   any existing object the test must change.
1. Establish an initial state that makes a missed change visible. For a
   read, include a distinguishable nonmatching object when a filter
   could return too much.
1. Supply noninteractive options such as **-Force** where applicable.
   Use **-ErrorAction** `Stop` where supported so unexpected errors
   stop the operation.
1. Verify the effect through an independent read when possible. Check
   identity as well as state. For delayed changes, poll for the expected
   state with a timeout and report the last safe observation on failure.
1. For an expected error, check the specific failure and any state the
   operation must preserve. Prefer a stable error identifier or type
   over **-ExceptionMessage** text that can vary by environment.

## Verify isolation and coverage

Keep dependent steps in order within one scenario. Independent scenarios
must run without an earlier scenario. Reuse an object across steps when
the scenario tests its lifecycle.

Plan cleanup before the first change. Account for partial setup and
failed assertions. Remove only objects the test created, in reverse
dependency order. Restore any original state and check for leftover
changes.

Trace the project's test paths, tags and job filters to confirm that the
intended environment selects each case. If the job lists files explicitly,
add each new path after the tests it depends on. For automatic discovery,
use the job's path and naming rules.

When results are available, check which cases ran, failed or were skipped
and whether cleanup succeeded. Report missing coverage and any results
you could not verify.
