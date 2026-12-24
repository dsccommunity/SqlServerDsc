---
description: Guidelines for implementing Desired State Configuration (DSC) class-based resources.
applyTo: "source/[cC]lasses/**/*.ps1"
---

# DSC Class-Based Resource Guidelines

**Applies to:** Classes with `[DscResource(...)]` decoration only.

## Requirements
- File: `source/Classes/020.{ResourceName}.ps1`
- Decoration: `[DscResource(RunAsCredential = 'Optional')]` (replace with `'Mandatory'` if required)
- Inheritance: Must inherit `ResourceBase` (part of module DscResource.Base)
- `$this.localizedData` hashtable auto-populated by `ResourceBase` from localization file
- value-type properties: Use `[Nullable[{FullTypeName}]]` (e.g., `[Nullable[System.Int32]]`)

## Required constructor

```powershell
MyResourceName () : base ($PSScriptRoot)
{
    # Property names where state cannot be enforced, e.g. IsSingleInstance, Force
    $this.ExcludeDscProperties = @()
}
```

## Required Method Pattern

```powershell
[MyResourceName] Get()
{
    # Call base implementation to get current state
    $currentState = ([ResourceBase] $this).Get()

    # If needed, post-processing on current state that can not be handled by GetCurrentState()

    return $currentState
}

[System.Boolean] Test()
{
    # Call base implementation to test current state
    $inDesiredState = ([ResourceBase] $this).Test()

    # If needed, post-processing on test result that can not be handled by base Test()

    return $inDesiredState
}

[void] Set()
{
    # Call base implementation to set desired state
    ([ResourceBase] $this).Set()

    # If needed, additional state changes that can not be handled by Modify()
}

hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
{
    # Use the key properties in $properties to look up the current state.
    # Return the current state as a hashtable.
}

hidden [void] Modify([System.Collections.Hashtable] $properties)
{
    # Always set desired state, $properties contain those that must change state
}
```

### When an object or prerequisite is missing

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

## Optional Method Pattern

```powershell
hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
{
    # Validate user-provided properties, $properties contains user assigned values
}

hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
{
    # Normalize user-provided properties, $properties contains user assigned values
}
```

## Required comment-based help

Add to .DESCRIPTION section:
- `## Requirements`: List minimum requirements
- `## Known issues`: Critical issues + pattern: `All issues are not listed here, see [all open issues](https://github.com/{owner}/{repo}/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+{ResourceName}).`
