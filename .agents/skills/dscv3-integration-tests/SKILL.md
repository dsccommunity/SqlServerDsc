---
name: dscv3-integration-tests
description: Create or update DSC v3 resource integration tests, including export.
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
target resource. Add a case for each combination that exercises a distinct
object, configuration or code path. Give each case a name, its desired
properties and the initial values needed to show the change.

In `BeforeAll`, combine the case's desired properties with common inputs
and values available only at run time. Supply all required keys and inputs.

## Check the configured properties

Use the resource definition to identify the purpose of each input.

- Use the keys to select the target. Check returned keys to confirm its
  identity. If the resource also enforces a key, check its configured value.
- Compare only the properties that the configuration supplies and the
  resource enforces. Use `$desired.ContainsKey('Mode')` to distinguish an
  omitted property from an explicit `$false` or `0`.
- For a partial list, check that the result contains each requested addition
  and omits each requested removal. Compare the entire list only when the
  configuration specifies the entire list.

Keep each CLI call, exit-code check, verbose result, and assertions in
the same `It`. Log only the result fields that are safe to display.

| Operation | Assertion |
| --- | --- |
| `get` | Check identity and the expected initial or configured values in `$result.actualState`. |
| `test` | Assert `$result.inDesiredState` with `Should-BeTrue` for compliance or `Should-BeFalse` for drift. |
| `set` | Check identity and the configured values in `$result.afterState`. Verify compliance separately with `test`. |

For a change, choose an object whose initial and desired states differ. For
creation or removal, run `get` and `test` on both sides of `set`. Assert
absence then presence for creation, or presence then absence for removal,
using the resource's representation of existence. Pass the same desired
input to both `test` calls and assert that `inDesiredState` changes from
false to true.

## Verify export when the manifest advertises it

Keep the export cases from the template only for resources with `export`
in `capabilities`. Run them while the test objects exist.

1. Exercise `dsc resource export` without input and with a filter. The
   adapter calls the parameterless overload only for empty input. If CI
   needs a connection credential, pass it through standard input with
   `--file -`. Test the parameterless overload separately.
1. Check the exit code before parsing the document. Inspect
   `resources[].type` and `resources[].properties`. Verify that the full
   result includes each expected object and the filter excludes unrelated
   objects. Check keys and actual settings independently of result order.
1. For a blank key or unsupported filter, check for a nonzero exit code
   and the expected validation error. An unrelated failure must fail the test.
1. **Never print the input, raw export, credentials, login names or
   passwords.** Verify that credential and login properties are empty on
   every result. Assert a Boolean so a failure cannot print a secret.
1. Check that connection-only properties are empty in both exports. For
   _Database Engine_ resources, check **Protocol** and **Port**. Verify
   managed ports separately.
1. Cover multiple matches, no matches and failed reads in unit tests.
   Some PowerShell adapter versions fail on empty output. Report this
   separately and keep the CLI exit-code check.

## Check that CI selects each new test file

Follow the integration job's configuration to the script or settings that
select its Pester tests. For automatic discovery, place each new file where
its path and name match the job's discovery rules. For an explicit file
list, add any missing path after the tests it depends on. Check that the
job's path and tag filters include the intended tests in every new file.
