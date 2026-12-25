---
name: create-dsc-resource
description: >-
  Create a DSC resource from a ticket or a description of the required
  behavior. Use when asked to implement a new class-based DSC resource
  or convert a MOF-based resource to a PowerShell class.
---

# Create a class-based DSC resource

Build one _PowerShell_ class for both _PowerShell DSC_ and _DSC v3_.
Users must be able to perform each operation from the command line with
the module's public commands, independently of DSC.

## Identify the required behavior

Read the ticket and its discussion, or use the supplied requirements.
Follow the target repository's instructions and use the skills it specifies.
Check the rules for each file before you work on it.

Identify the object, its keys, prerequisites, supported states and changes.
For each change, determine what the resource owns and what it must preserve.
Check comparable resources, the module's dependencies and the product API.
Resolve questions from these sources first. Ask the user when a remaining
choice changes the public interface or behavior.

Compare the proposed name with exported resource names, including each MOF
`FriendlyName`. Ignore case. Replacing a MOF resource under the same name is
a breaking change. Compare its schema, defaults and behavior with the new
design.
Explain the benefits, affected configurations and migration steps. Offer
to keep the MOF resource and give the class a different name. Get explicit
approval before you replace the MOF resource.

## Implement the public commands first

Design the commands for users of the product API. Check the operations
and parameter combinations that the product supports. Find existing public
commands for each operation, including commands shared with other resources.
Reuse them, extend them compatibly or add the missing commands.

- Provide at least one `Get-*`, `Test-*` and `Set-*` command for the feature.
  Give each test a useful condition, such as existence or validity.
  Use `Set-*` to update an existing object. Add `New-*`, `Remove-*`, `Add-*`
  and other operations as needed. Several commands can use the same verb.
- Check the steps in creation, updates and recovery. Expose operations
  that users can perform independently as public commands. For example,
  consider `Enable-*` and `Disable-*` when users can change the enabled
  state independently, even if `New-*` or `Set-*` accepts **Enabled**.
  Reuse these commands for the same operations in other commands.
- Design parameter sets, pipeline inputs, output types and counts, defaults,
  errors and confirmation behavior independently of the DSC properties.
  Include useful command-line scenarios that DSC cannot express. Check
  whether likely extensions would force a change to an existing call.
- Check shared dependencies and existing functions before adding a private
  function. Identify its callers and explain why they need the same internal
  operation. Keep single-use internal logic with its caller.

Implement and verify the commands with the project's build and test workflow.
Check that a user can read, test and change state without a resource instance.
For each required operation, identify the command, parameter set, expected
result and how to distinguish a missing object from a failed read.

## Select the base class

Find `class ResourceBase` in the version of _DscResource.Base_ that the
project uses. Search class declarations for subclasses of `ResourceBase`.
Repeat the search with each subclass name to find indirect descendants.
Trace each candidate's full inheritance chain. Compare inherited keys,
connection handling, constructors, exclusions and method overrides with the
resource requirements. Use the best matching descendant at any depth.
Otherwise, inherit directly from `ResourceBase`.

If `ResourceBase` is missing or unsuitable, explain the reason, recommend a
solution and wait for the user's decision before you proceed with the class.

## Adapt the class

Use the [class template](assets/class-resource.template.ps1). Replace
`ExampleItem`, its help, properties, localization keys and command calls.
Match the constructor and method dispatch to the selected base class.
Preserve inherited keys, exclusions and overrides.
Remove optional hooks and lifecycle operations the resource does not need.

Map each DSC property to its source and, if configurable, its effect.
Keep product operations in the public commands. Use the class to translate
values, validate DSC property combinations and select commands. Extract a
hidden method when multiple paths need the same DSC-specific operation.

If `Test()` reports unexpected drift or `Modify()` receives unexpected
values, start at `ResourceBase.Compare()`. Trace missing desired values
to `GetDesiredState()` and `NormalizeProperties()`. For comparison errors,
check exclusions and the call to `Compare-DscParameterState`. For missing
changes, follow `ConvertFrom-CompareResult` in `Set()`.

- Use the base comparison for `Test()`. Call public `Test-*` commands where
  their condition is needed. In `GetCurrentState()`, handle only confirmed
  absence as a missing object. Propagate read errors before any change.
  Adapt error handling to the project's helpers and the command's errors.
- Map only the inputs accepted by the selected parameter set. Preserve
  explicit `$false` and `0`. Use the differences passed to `Modify()` to
  select changes. Supply required companion values from the desired state.
  Check creation requirements only on paths that create an object.
- Distinguish permission to replace an object from suppression of command
  prompts. After creation or replacement, apply any requested settings
  that the operation reset, even if they matched before the change.

## Verify the complete change

Follow the project's conventions for exports, localization, help, examples,
release notes and tests. Include examples for both command-line use and DSC.
Check that the built module exposes the resource and its public commands.

If the build uses `Create_DscAdaptedResourceManifests`, open the resource's
`*.dsc.adaptedResource.json` beside the built module. Compare
`schema.embedded.required` and `schema.embedded.properties` with the class,
including inherited properties. If a type differs, run
`New-DscAdaptedResourceManifest` on a minimal class with that property
to isolate the cause.

Cover the commands and class with unit tests and integration tests. Include
both the _PowerShell DSC_ Local Configuration Manager and _DSC v3_ when the
project has test infrastructure for both. Use only the test environments
that the project permits.

For each test file, start at the CI job that runs its suite. Follow the
test command to its path and tag filters, including any values supplied
by the job matrix. Check that both filters select the intended cases.
For explicit file lists, check that prerequisites run first.

Verify that each supported change reaches the desired state in one `Set()`
call and that a second call makes no changes. Check independent calls,
missing prerequisites and failed reads. Report the selected base class,
command coverage, breaking changes and checks completed or left for CI.
