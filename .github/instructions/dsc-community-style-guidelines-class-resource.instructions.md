---
description: Guidelines for implementing Desired State Configuration (DSC) class-based resources.
applyTo: "source/[cC]lasses/**/*.ps1"
---

# DSC Class-Based Resource Guidelines

Apply these rules to classes with the `[DscResource()]` attribute.
Follow the [resource documentation guidelines][help] for class help.

[help]: ./dsc-community-style-guidelines-resource-documentation.instructions.md

## Class and properties

- Put the class in `source/Classes/020.{ResourceName}.ps1`.
- Use `[DscResource(RunAsCredential = 'Optional')]`. Use `'Mandatory'` if
  the resource requires a run-as credential.
- Inherit from `ResourceBase` in _DscResource.Base_ directly or indirectly.
  Pass `$PSScriptRoot` to the direct `ResourceBase` constructor so it can
  load `$this.localizedData`. For a subclass, check its constructor first.
- Append properties that DSC cannot enforce to
  `$this.ExcludeDscProperties` with `+=`. Keep the inherited exclusions.
- For optional value types other than enums, use a nullable type such
  as `[Nullable[System.Int32]]` to preserve an explicit `0` or `$false`.
- Declare enum properties with the enum type directly.
  _Windows PowerShell DSC_ cannot import a resource with a nullable enum.
  For [optional enums][enum], check how the base class handles zero.

[enum]: ../../.agents/skills/create-dsc-resource/SKILL.md#optional-enums

## Method responsibilities

Delegate `Get()`, `Test()` and `Set()` to the base implementation. Keep
product operations in public commands that users can call without DSC.

- If needed, use `NormalizeProperties()` to prepare the desired values
  and `AssertProperties()` to validate them before the read.
- In `GetCurrentState()`, use the supplied keys to read the object with
  public commands. Return a hashtable of current DSC property values.
- In `Modify()`, use the supplied differences to select the public commands
  that apply the desired state.

## DSC v3 export

Support export when the resource can meaningfully enumerate the objects
it manages. Use the `create-dsc-resource` skill when adding or changing
export behavior.

Export a configuration that users can apply without reconstructing keys
or managed settings. Preserve a login name when it is a required key for
the managed object.

Leave authentication usernames, credentials and passwords empty, including
inherited properties. Users supply these inputs separately. Keep login
names and secrets out of diagnostics and error messages.

## When an object or prerequisite is missing

Handle missing prerequisites independently of resource execution order.
Support separate calls to `Get()`, `Test()`, and `Set()`. Check that each
required object exists before you use it, even when the configuration
specifies `DependsOn`. Another resource can create the object between calls.

- If the lookup confirms absence, return a hashtable from `GetCurrentState()`
  that lets `Get()` report the current state without throwing. Use
  `Ensure = Absent` if the resource has **Ensure**.
- If the desired state requires the missing object or prerequisite,
  `Test()` returns `$false`. Skip checks that depend on it. If the managed
  object is absent and `Ensure = Absent`, `Test()` returns `$true`.
- In `Set()`, check the current state again. If the desired state is met,
  skip `Modify()`. If a prerequisite that this resource cannot create is
  still missing, call `New-ObjectNotFoundException` before making changes.
  If this resource manages creation of the missing object, call `Modify()`
  to create it.
- If a read fails and leaves the state unknown, propagate the error.
  Stop `Set()` before it calls `Modify()`.
