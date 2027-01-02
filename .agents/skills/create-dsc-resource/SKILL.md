---
name: create-dsc-resource
description: >-
  Create a DSC resource from a ticket or a description of the required
  behavior. Use for new class-based resources, conversions and resource
  deprecations, or when adding or changing DSC v3 export.
---

# Create a class-based DSC resource

Use one _PowerShell_ class per resource for both _PowerShell DSC_ and _DSC v3_.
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

Name each resource after the object, setting or relationship whose
desired state it manages. When several resources manage different
aspects of the same object, include the specific aspect in each name.
Choose a name that applies to all supported states.

Compare proposed names with exported resource names, including each MOF
`FriendlyName`. Ignore case. Replacing a MOF resource under the same name
can break existing configurations. Explain the impact and migration steps.
Offer to keep the MOF resource and give the class a different name. Get
explicit approval before replacing the MOF resource.

### Preserve existing functionality

Apply this check only when converting a resource or deprecating one that
provides some of the same functionality. Compare the old resource with the
complete set of replacements, even when the names differ.

1. Read the schema, implementation, examples and tests. Verify intended
   behavior against the product API. Identify defects separately.
1. Map every property, example and supported scenario to the replacement
   resources and settings. Compare keys, defaults, omitted values,
   prerequisites, creation, updates, removal and effects on shared objects.
   Explain how users can reproduce the old result when defaults or steps
   change.
1. Carry each scenario into the replacement tests. Check the assertions
   before retiring the old tests. Report any cases that still need CI.

The replacements may add or improve functionality. Preserve every supported
capability unless the user explicitly accepts that specific loss. Close each
gap or obtain that decision before completing the conversion or deprecation.
Approval to change a name does not cover a loss of functionality.

## Implement the public commands first

For each operation, describe what the user wants to do and the result
they expect. Check which parameter combinations the product supports.
Find existing public commands by behavior, including commands that other
resources use. Reuse them, extend them compatibly or add missing commands.

Choose each command name independently of the DSC resource name. Choose
a verb that describes the action the user requests. Use `Get-Verb` to
verify that the verb is approved. Choose a singular noun that identifies
the result for `Get-*`, the condition for `Test-*` or the target of a change.
Check that a user can infer the action and result from the name without
knowing which resource calls the command.

- Provide `Get-*` and `Test-*` commands for the feature. Choose the verb for
  each change, such as `Set-*` to change properties of an existing object
  or `Install-*` to install a component. Commands for the same resource can
  use different nouns. For example, use `ComponentVersion` to get the
  installed version and `Component` to install the component.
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

### Optional enums

Trace how the resource and its base classes collect desired values and
build command parameters. Check overrides and the dependency versions
the project uses. Inspect each call to `Get-DscProperty`, including any
in `GetDesiredState()` and `Modify()`.

**IgnoreZeroEnumValue** drops every zero-valued enum property selected
by the call, including inherited properties. Before using the switch,
check the numeric values of every enum the call selects. For each enum
that can start at `1` without breaking existing numeric mappings, verify
that its first configurable member is explicitly assigned `1`.

- Any enum can reserve `0` for an unmanaged property, regardless of the
  member's name. Verify that it causes no drift and that the resource
  omits the corresponding command parameter.
- If any enum needs `0` as a valid setting, preserve it and filter by
  property instead of using the switch for the whole call. Verify that
  the resource enforces the setting.
- If both cases occur in one call, test both properties set to `0`
  together and verify that only the unmanaged one is omitted.

For export, inspect how the target adapter serializes the value. Document
what it means for that property and test the exported properties on the
unchanged target with `dsc resource test`.

## Implement DSC v3 export

Export a configuration that users can apply without reconstructing keys
or managed settings. Each instance must identify the original object.
Applying the configuration to the unchanged target must preserve the
managed state. Document any inputs that users must supply separately.

Check whether public commands can list every managed object and read its
settings. One settings object per target also qualifies. Extend or add
public commands if necessary. Identify any remaining limits before you
implement export. If you omit export, explain why.

Declare both static `Export()` overloads from the template on the resource
itself. The manifest generator checks methods declared on that class.
Preserve the existing LCM methods and properties. Reuse the bundled base
class's `ExportInstances()` if it handles discovery. Otherwise, implement
it as shown in the template.

1. Define the unfiltered scope, filter keys and connection inputs. Reject
   blank keys and unsupported filters before discovery. Check the defaults
   on a new filter instance. Omitted keys must allow partial matches.
   Apply each supplied key using the product's lookup rules. Return an
   empty array for no matches. Stop on a failed read.
1. Build a fresh instance per match. Pass all keys, including inherited
   keys, and mandatory settings to `NewExportInstance()`. It
   defaults **Ensure** to `Present`. If the base class lacks this helper,
   construct the resource from the same explicit list of safe properties.
   Preserve `$false` and `0`.
1. Read managed settings from the target. Preserve a login name when it
   is a required key for the managed object. Leave connection-only inputs,
   authentication usernames, credentials and passwords empty. Check
   constructor defaults, strings and nested objects for secrets.
1. Document the scope and show a filtered example. Where possible, verify
   that different connections to the same object return the same settings.
   Call the skill tool with `dscv3-integration-tests` to verify that the
   resource accepts the serialized export as desired state.

## Document a feature that uses several resources

When users need several resources for one task, provide a complete example
under `source/Examples/Resources/`. Use **DependsOn** for the dependencies.
Add a plain-language guide under `source/WikiSource/` with `Category: How-to`
in the YAML front matter. Link to the example.

- Show which resources are required, optional or already available. Use a
  table and a dependency tree to show which steps can run independently.
- Explain prerequisites, manual steps, how to verify the result and how
  to remove the setup without deleting shared objects. Use GitHub alerts
  for risks or easy-to-miss actions.
- For a migration, show how to preserve existing settings and data.

Check the guide against the example and verify the generated sidebar entry.

## Deprecate a resource

When the user requests deprecation, keep the implementation, schema,
localized messages and export available until removal. For an overlapping
replacement, complete the functionality comparison first.

1. Document the migration path. List the resource in the deprecated section
   of `source/WikiSource/Home.md`. State that a future release will remove it.
1. Put `### Deprecated` first under `## [Unreleased]` in `CHANGELOG.md`.
   Reuse the section if it exists. Identify the replacement and link to
   migration guidance when available.
1. Remove the old resource's documentation, examples, unit tests, integration
   tests and test configurations. Remove their references from the CI jobs
   and test guides. Keep shared files that other resources still use.
1. Verify that the built module still exports the deprecated resource and
   that CI selects the replacement tests. Check for stale file references.

## Verify the complete change

Follow the project's conventions for exports, localization, help, examples,
release notes and tests. Include examples for both command-line use and DSC.
Check that the built module exposes the resource and its public commands.

If the build uses `Create_DscAdaptedResourceManifests`, open the resource's
`*.dsc.adaptedResource.json` beside the built module. Compare
`capabilities` with the methods on the resource. Check `schema.required`,
`schema.properties`, `schema.x-dsc-getRequired` and
`schema.x-dsc-outputSchema` against the class, including inherited
properties. Check the adapter's property names and `writeOnly` flags.
For export, check that unset values in actual results fit the generated
schema. If a type differs, run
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
