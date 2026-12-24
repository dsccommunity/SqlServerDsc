---
name: dscv3-integration-tests
description: Use only when creating a DSC v3 resource integration test.
---

# DSC v3 resource integration tests

## Place the test in its CI environment

Copy the [template](assets/resource-integration.template.ps1) to
`tests/Integration/Resources/DSCv3_{ResourceFriendlyName}.Integration.Tests.ps1`.
Follow the project's integration test instructions for coverage. Keep the
Local Configuration Manager (LCM) test separate from the DSC v3 test.

Exercise the installed resource against real objects in CI only.
Use `Get-ComputerName` for the CI host name where that helper is available.
For PowerShell setup and cleanup commands, use `-Force` where needed to prevent
prompts and `-ErrorAction 'Stop'` where supported. For expected PowerShell
errors, use `Should-Throw` without matching exception message text.

## Adapt the template

Replace `ExampleModule` and `ExampleResource` in the header and CLI calls.
Set the resource friendly name in `BeforeDiscovery` for the `Describe` name
and in `BeforeAll` for the test run.

Replace the CI tag, object name and example properties with values for the
target resource. Add a case in `BeforeDiscovery` for each combination that
exercises a distinct object, configuration or code path. Give each case a
name, its desired properties and its expected state before and after the
change. Include properties that must stay unchanged in the expected state.

Use `Context -ForEach` for scenarios that share the same steps. Use the
scenario name only in test titles. In `BeforeAll`, combine the common
inputs and any values available only at run time with the case's desired
properties. Read the properties directly from the case. Avoid a `switch`
on the scenario name. Supply all required properties and leave out
optional properties that the case intentionally omits.

Keep each CLI call, exit-code check, verbose result, and assertions in
the same `It`. Log only the result fields that are safe to display.

| Operation | Assertion |
| --- | --- |
| `get` | Compare the object's identity and relevant current properties in `$result.actualState` with their expected values. |
| `test` | Assert `$result.inDesiredState` with `Should-BeTrue` for compliance or `Should-BeFalse` for drift. |
| `set` | Compare changed properties in `$result.afterState` with the desired values, or run `test` with the same input and assert compliance. |

For a change, choose an object whose initial and desired states differ. For
creation or removal, run `get` and `test` on both sides of `set`. Assert
absence then presence for creation, or presence then absence for removal,
using the resource's representation of existence. Pass the same desired
input to both `test` calls and assert that `inDesiredState` changes from
false to true.

## Check that CI selects each new test file

Follow the integration job's configuration to the script or settings that
select its Pester tests. For automatic discovery, place each new file where
its path and name match the job's discovery rules. For an explicit file
list, add any missing path after the tests it depends on. Check that the
job's path and tag filters include the intended tests in every new file.
