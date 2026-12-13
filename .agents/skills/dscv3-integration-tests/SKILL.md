---
name: dscv3-integration-tests
description: Use only when creating a DSC v3 resource integration test.
---

# DSC v3 resource integration tests

## Place the test in its CI environment

Copy the [Pester 6 template](assets/resource-integration.template.ps1) to the
repository's integration test directory. In DSC Community modules, use
`tests/Integration/Resources/DSCv3_{ResourceFriendlyName}.Integration.Tests.ps1`.
DSC v3 coverage is optional and supplements any required Local Configuration
Manager (LCM) integration test.

Exercise the installed resource against real objects. Local integration runs
require an explicit user request and repository permission.
Use `Get-ComputerName` for the CI host name where that helper is available.
For PowerShell setup and cleanup commands, use `-Force` where needed to prevent
prompts and `-ErrorAction 'Stop'` where supported. For expected PowerShell
errors, use `Should-Throw` without matching exception message text.

## Adapt the template

Replace `ExampleModule` and `ExampleResource` in the header and CLI calls.
Keep the friendly name in both Pester phases so it is available during
discovery and the test run. The header loads `DscResource.Test` using the
DSC Community build layout. Adjust the dependency bootstrap if the repository
uses a different layout.

Replace the CI tag, object name, properties, and expected states with values
for the scenario. Supply all inputs required by the resource schema. Give each
parameter combination that exercises a distinct object, desired state,
configuration, or code path its own `It` case. Keep shared setup in
`BeforeAll` and each CLI call, exit-code check, verbose result, and assertions
in the same `It`.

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
