---
description: Localize messages in production PowerShell scripts.
applyTo: "source/*.ps1,source/{Classes,Enum,Modules,Private,Public}/**/*.ps1"
---

# Localization Guidelines

## Requirements

- Use string keys for all messages in production code. This includes
  `Write-Debug`, `Write-Verbose`, `Write-Warning`, `Write-Error`,
  `$PSCmdlet.WriteError()`, `$PSCmdlet.ThrowTerminatingError()`, and
  `$PSCmdlet.ShouldProcess()`.
- Remove a string key when the last reference to it is removed.
- Assume `$script:localizedData` is available.

## String Files

- Commands/functions: `source/en-US/{MyModuleName}.strings.psd1`
- Class resources: `source/en-US/{ResourceClassName}.strings.psd1`

## Key Naming Patterns

- Format: `Verb_FunctionName_Action` (underscore separators), e.g. `Get_Database_ConnectingToDatabase`

## String Format

```powershell
ConvertFrom-StringData @'
    KeyName = Message with {0} placeholder. (PREFIX0001)
'@
```

## String IDs

- Format: `(PREFIX####)`
- PREFIX: First letter of each word in class or function name (SqlSetup → SS, Get-SqlDscDatabase → GSDD)
- Number: Sequential from 0001

## Usage

```powershell
Write-Verbose -Message ($script:localizedData.KeyName -f $value1)
```
