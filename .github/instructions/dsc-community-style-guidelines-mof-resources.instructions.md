---
description: Guidelines for implementing MOF DSC resources.
applyTo: "source/DSCResources/**/*.psm1"
---

# MOF-based Desired State Configuration (DSC) Resources Guidelines

## Required Functions
- Every DSC resource must define: `Get-TargetResource`, `Set-TargetResource`, `Test-TargetResource`
- Export using `*-TargetResource` pattern

## Function Return Types
- `Get-TargetResource`: Must return hashtable with all resource properties
- `Test-TargetResource`: Must return boolean ($true/$false)
- `Set-TargetResource`: Must not return anything (void)

## Parameter Guidelines
- `Get-TargetResource`: Only include parameters needed to retrieve actual current state values
- `Get-TargetResource`: Remove non-mandatory parameters that are never used
- `Set-TargetResource` and `Test-TargetResource`: Must have identical parameters
- `Set-TargetResource` and `Test-TargetResource`: Unused mandatory parameters: Add "Not used in <function_name>" to help comment

## Required Elements
- Each function must include `Write-Verbose` at least once
  - `Get-TargetResource`: Use verbose message starting with "Getting the current state of..."
  - `Set-TargetResource`: Use verbose message starting with "Setting the desired state of..."
  - `Test-TargetResource`: Use verbose message starting with "Determining the current state of..."

## When an object or prerequisite is missing

Handle missing prerequisites independently of resource execution order.
Support separate calls to `Get-TargetResource`, `Test-TargetResource`, and
`Set-TargetResource`. Check that each required object exists before you use
it, even when the configuration specifies `DependsOn`. Another resource can
create the object between calls.

- If the lookup confirms absence, return the current state hashtable from
  `Get-TargetResource` without throwing. Use the properties in the schema
  to report the state. For example, _SqlRS_ returns `IsInitialized = $false`
  if the Report Server instance is missing.
- If the desired state requires the missing object or prerequisite,
  `Test-TargetResource` returns `$false`. Skip checks that depend on it.
  If the managed object is absent and `Ensure = Absent`, return `$true`.
- In `Set-TargetResource`, check the current state again. If the desired
  state is met, return. If a prerequisite that this resource cannot create
  is still missing, call `New-ObjectNotFoundException` before making changes.
  Create the missing object if this resource manages its creation and the
  desired state requires it.
- If a read fails and leaves the state unknown, propagate the error and
  stop before you make changes.

## Error Handling for MOF-based resources

- Use `try/catch` blocks to handle exceptions
- For private functions, follow the [module error handling rules][errors].
- In `*-TargetResource` functions, use one of these `New-*Exception` commands
  for terminating errors.
  - [`New‑InvalidDataException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91InvalidDataException)
  - [`New-ArgumentException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91ArgumentException)
  - [`New-InvalidOperationException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91InvalidOperationException)
  - [`New-ObjectNotFoundException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91ObjectNotFoundException)
  - [`New-InvalidResultException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91InvalidResultException)
  - [`New-NotImplementedException`](https://github.com/dsccommunity/DscResource.Common/wiki/New%E2%80%91NotImplementedException)

[errors]: ./dsc-community-style-guidelines-error-handling.instructions.md#public-commands-and-private-functions

## MOF Resource Localization

- Load localized strings with `Get-LocalizedData` at the start of the module.
- Use a localized string key for each resource message.
- Remove a string key when the last reference to it is removed.

### File Structure

- Create `en-US` folder in each resource directory
- Name strings file: `DSC_<ResourceName>.strings.psd1`
- Use names returned from `Get-UICulture` for additional language folder names

### String File Format

- In `.strings.psd1` files, use underscores as word separators in localized
  string key names (for multi-word keys)
