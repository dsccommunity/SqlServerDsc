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
