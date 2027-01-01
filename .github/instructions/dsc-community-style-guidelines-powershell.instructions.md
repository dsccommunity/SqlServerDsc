---
description: Guidelines for writing PowerShell scripts and modules.
applyTo: "{**/*.ps1,**/*.psm1,**/*.psd1}"
---

# PowerShell Guidelines

## Naming

- Use descriptive names (3+ characters, no abbreviations)
- Functions: PascalCase with Verb-Noun format using approved verbs
- Parameters: PascalCase
- Variables: camelCase
- Keywords: lower-case
- Classes: PascalCase
- Include scope for script/global/environment variables: `$script:`, `$global:`, `$env:`

## File naming

- Class files: `###.ClassName.ps1` format (e.g. `001.SqlReason.ps1`, `004.StartupParameters.ps1`)

## Formatting

### Indentation & Spacing
- Use 4 spaces (no tabs)
- One space around operators: `$a = 1 + 2`
- One space between type and variable: `[String] $name`
- One space between keyword and parenthesis: `if ($condition)`
- No spaces on empty lines
- Aim for 120 characters or fewer per line. Flag or wrap a longer line only
  when a line break improves readability.

### Braces

- Newline before opening brace (except variable assignments)
- One newline after opening brace
- Two newlines after closing brace (one if followed by another brace or continuation)

### Quotes

- Use single quotes unless variable expansion is needed: `'text'` vs `"text $variable"`

### Arrays

- Single line: `@('one', 'two', 'three')`
- Multi-line: each element on separate line with proper indentation
- Do not use the unary comma operator (`,`) in return statements to force
  an array

### Hashtables

- Empty: `@{}`
- Each property on separate line with proper indentation
- Properties: Use PascalCase

### Comments


- Keep existing comments when you change code. Update any comment that
  no longer describes the code accurately.
- Remove a comment only when you remove the code it describes without
  replacing it.
- For a one-line comment, use `# Comment` on its own line. Start the text
  with a capital letter.
- Use a block comment for two or more lines of text, even when a single
  sentence wraps. Put each delimiter (`<#` and `#>`) on its own line and
  indent the text between them.
- No commented-out code

### Comment-based help

Use plain text for functions, including those in MOF-based DSC resources.
Use PowerShell help keywords to organize the text. Markdown headings
inside a section such as `.NOTES` can cause _PlatyPS_ to reject the
section when it generates external help.

Class-based DSC resources use a separate documentation process that
supports Markdown in the class's comment-based help. Follow the
[resource documentation guidelines][resource-docs] for these classes.

[resource-docs]: ./dsc-community-style-guidelines-resource-documentation.instructions.md

- Always add comment-based help to all functions and scripts
- Comment-based help: SYNOPSIS, DESCRIPTION (40+ chars), PARAMETER, EXAMPLE sections before function/class
- Comment-based help indentation: keywords 4 spaces, text 8 spaces
- Include examples for all parameter sets and combinations
- Use inline code for type names in `.INPUTS` and `.OUTPUTS`. Give each
  type its own section and a one-line description.
- In `.INPUTS`, list each type accepted through the pipeline. Use `None.`
  if the function accepts no pipeline input.
- In `.OUTPUTS`, list each return type. Match both `[OutputType()]` and
  the values returned. Use `None.` if the function returns no output.
- For public commands and private functions, use `.NOTES` only for critical
  constraints, side effects, security, version compatibility or breaking
  changes. Use as much detail as readers need.

When you add or change help for a public command, rebuild the module.
Use `New-MarkdownHelp` for each affected command, then run
`New-ExternalHelp` on the generated Markdown. Verify that both steps
succeed and that the changed content appears in the XML help file.

## Functions

- Avoid aliases (use full command names)
- Avoid `Write-Host` (use `Write-Verbose`, `Write-Information`, etc.)
- Avoid `Write-Output` (use `return` instead)
- Avoid `ConvertTo-SecureString -AsPlainText` in production code
- Don't redefine reserved parameters (Verbose, Debug, etc.)
- Never use backtick as line continuation in production code.
- Use `[Alias()]` attribute for function aliases, never `Set-Alias` or `New-Alias`

### Functions with the Test verb

Return exactly one Boolean value per input item from a `Test-*` function.
Return `$true` if the condition is met and `$false` otherwise.
When testing whether an object exists, return `$false` without an error
if the lookup confirms that the object is missing.

## Output streams

- In public commands, omit secrets and other sensitive data from messages
  passed to `Write-Debug`, `Write-Verbose`, `Write-Information` and
  `Write-Warning`.
- Use `Write-Debug` for: Internal diagnostics; Variable values/traces; Developer-focused details
- Use `Write-Verbose` for: High-level execution flow only; User-actionable information
- Use `Write-Information` for: User-facing status updates; Important operational messages; Non-error state changes
- Use `Write-Warning` for: Non-fatal issues requiring attention; Deprecated functionality usage; Configuration problems that don't block execution
- Localize messages only in production code. Use inline messages for
  diagnostics in tests, examples, build scripts, and agent skills.

## ShouldProcess Required Pattern

Every state-changing public command in `source/Public/**` must declare
`[CmdletBinding(SupportsShouldProcess)]`. Set `ConfirmImpact` to `'Low'`,
`'Medium'` or `'High'` according to the risk.

Call `$PSCmdlet.ShouldProcess()` in the public command by default. Delegate
the check to a private function in `source/Private/**` only when it can
identify the affected targets more precisely or share the same check
across multiple existing or planned public commands.

When you delegate, declare `SupportsShouldProcess` on the private function
too. Forward **WhatIf**, **Confirm** and **Force** when the caller supplies
them.

If the public command delegates all checks and never calls `ShouldProcess()`
itself, suppress `PSShouldProcess` on that command. In the justification,
name the private function and explain which change it checks.

Call `$PSCmdlet.ShouldProcess()` once per change, immediately before the
change, even when the caller supplies **Force**. Apply the change only if
the call returns `$true`.

With **Verbose** enabled, `ShouldProcess()` writes `$descriptionMessage`
when it approves a change automatically. With `-Verbose -Confirm:$true`,
it prompts for confirmation and omits that verbose message. If the command
needs a verbose record of a confirmed change, use `Write-Verbose` after
the change succeeds. Describe the result so the automatic path does not
repeat the proposed action.

- Ensure `$descriptionMessage` explains what will happen
- Ensure `$confirmationMessage` succinctly asks for confirmation
- Keep `$captionMessage` short and descriptive (no trailing `.`)

This example uses localized messages for production code.

```powershell
$descriptionMessage = $script:localizedData.FunctionName_Action_ShouldProcessDescription -f $param1, $param2
$confirmationMessage = $script:localizedData.FunctionName_Action_ShouldProcessConfirmation -f $param1
$captionMessage = $script:localizedData.FunctionName_Action_ShouldProcessCaption

if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
{
    # state changing code
}
```

## Force Parameter Pattern

Include a **Force** switch on every state-changing public command, even
when it delegates all checks, and on every private function that calls
`$PSCmdlet.ShouldProcess()` or `$PSCmdlet.ShouldContinue()`.

For `ShouldProcess()`, suppress the prompt with **Force** unless the caller
supplies `-Confirm:$true`. Always call `ShouldProcess()` so `-Force -WhatIf`
reports the proposed change and leaves the target unchanged.

Read **Confirm** from `$PSBoundParameters`. PowerShell does not create a
`$Confirm` variable for this common parameter. Reading that variable can
fail under strict mode.

```powershell
if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
{
    $ConfirmPreference = 'None'
}
```

Use `$PSCmdlet.ShouldContinue()` only when a change needs an additional
prompt after `ShouldProcess()` returns `$true`. `ShouldContinue()` ignores
`$ConfirmPreference`, including when the caller supplies `-Confirm:$false`.
With **Force**, skip this prompt. Otherwise, apply the change only if
`ShouldContinue()` returns `$true`.

With `-Force -Confirm:$true`, `-Confirm:$true` tells `ShouldProcess()` to
ask the caller to approve the proposed change. If the caller approves,
the **Force** check skips `ShouldContinue()` to avoid a second prompt.

```powershell
if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
{
    if ($Force.IsPresent -or $PSCmdlet.ShouldContinue($question, $captionMessage))
    {
        # Apply the change.
    }
}
```

### Structure

```powershell
<#
    .SYNOPSIS
        Brief description

    .DESCRIPTION
        Detailed description

    .PARAMETER Name
        Parameter description

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Returns the requested name.

#>
function Get-Something
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [System.String]
        $OptionalParam
    )

    # Implementation
}
```

### Requirements

- Include `[CmdletBinding()]` on every function
- Parameter block at top
- Parameter block: `param ()` if empty, else opening/closing parentheses on own lines
- `[OutputType({return type})]` for functions with output, no output use `[OutputType()]`
- All parameters use `[Parameter()]` attribute, mandatory parameters use `[Parameter(Mandatory = $true)]`
- Parameter attributes on separate lines
- Parameter type on line above parameter name
- Parameters separated by blank line
- Parameters should use full type name.
- `ValueFromPipeline` must be consistent across all parameter sets declarations for the same parameter

### Switch parameters

Use `[System.Management.Automation.SwitchParameter]` for true-or-false
options on module functions. Use `[System.Boolean]`
only when the input contract requires Boolean data, such as Boolean values
received from the pipeline.

When omission and explicit `$false` have different effects, check whether
the caller supplied the switch before you read its value. For example,
use `$PSBoundParameters.ContainsKey('Enabled')` when omitting **Enabled**
preserves the current state. Describe both cases in the parameter help.

## Best Practices

### Code Organization

- Use named parameters in function calls
- Use splatting for long parameter lists
- Treat `$PSBoundParameters` as read-only. To change the forwarded parameters,
  copy them with `$parameters = @{} + $PSBoundParameters` and edit the copy.
- To override a forwarded parameter, remove it from the copy and pass it
  explicitly after the splat. PowerShell versions before 7.1 reject
  duplicate parameters.
- Limit piping to one pipe per line
- Assign function results to variables rather than inline calls
- Return a single, consistent object type per function
- For most .NET types, use the `::new()` static method instead of `New-Object`, e.g., `[System.DateTime]::new()`.

### Security & Safety

- Use `PSCredential` for credentials
- Avoid hardcoded computer names, use cross-platform [`Get-ComputerName`](https://github.com/dsccommunity/DscResource.Common/wiki/Get%E2%80%91ComputerName) instead of `$env:COMPUTERNAME`
- Place `$null` on left side of comparisons
- Don't use `Invoke-Expression` (use `&` operator)
- Use CIM commands instead of WMI commands

### Variables

- Avoid global variables (exception: `$global:DSCMachineStatus`)
- Use declared variables more than once
- Avoid unnecessary type declarations when type is clear
- Use full type name when type casting
- No default values for mandatory or switch parameters

## File Rules

- End files with only one blank line
- Use line endings based on .gitattributes policy
- Maximum two consecutive newlines
- No line shall have trailing whitespace

## File Encoding

- Use UTF-8 encoding (no BOM) for all files

## Module Manifest

- Don't use `NestedModules` for shared commands without `RootModule`
