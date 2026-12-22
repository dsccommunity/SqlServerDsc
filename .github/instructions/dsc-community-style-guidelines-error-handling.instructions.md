---
description: Error handling in PowerShell commands, functions, and DSC resources.
applyTo: "source/**/*.ps1,source/**/*.psm1"
---

# Error handling

## Ignoring errors

- Never leave a `catch` block empty.
- Use `-ErrorAction 'SilentlyContinue'` only when the caller can safely
  ignore every non-terminating error from that command.
- To ignore an expected terminating error, catch only that failure.
  Document why it is safe to continue and handle the expected condition
  explicitly. Propagate unexpected errors.

## Required calls

When a function or resource depends on a call, put the call inside `try`.

- For a cmdlet or advanced function, use `-ErrorAction 'Stop'` to make
  non-terminating errors catchable. Without `try` and `catch`, the caller
  can continue after the command calls `$PSCmdlet.ThrowTerminatingError()`.
- For a native executable, check `$LASTEXITCODE` immediately after it
  exits. Use the program's documented success codes.

If a call signals failure through its return value or exit code, check
the result before running any dependent operation.

## Public commands and private functions

The _current function_ is the advanced function you are writing or reviewing.
Decide what work it can safely complete after each failure. Its caller decides
whether to continue the calling script.

### Report a failure

Use `Write-Error` or `$PSCmdlet.WriteError()` for a non-terminating error.
If the caller checks `$?` immediately after the pipeline, use
`$PSCmdlet.WriteError()` so the caller sees `$false`. With `Write-Error`,
the caller can see `$true` even after a failure.

By default, execution continues. Skip any work that requires the failed
operation to succeed.

- Use `return` to exit a function without named blocks.
- Use `return` in `process` to finish the current pipeline item.
- Use `continue` inside a loop to skip the current iteration.

Use `return` without a value to exit without emitting a result. Use
`return $null` only when the caller expects an explicit null item in
the pipeline.

If the failure invalidates the entire operation or makes it unsafe to
continue, use `$PSCmdlet.ThrowTerminatingError($errorRecord)` to stop the
current pipeline. A `return` in `begin` still allows `process` and `end` to run.

### Handle failures from commands and .NET methods

1. Follow [Required calls](#required-calls) for commands. Put .NET method
   calls that can fail inside `try` as well.
1. In `catch`, use `$PSCmdlet.ThrowTerminatingError($_)` if the current
   function cannot continue. If only one independent item failed, use
   `Write-Error -ErrorRecord $_` or `$PSCmdlet.WriteError($_)` and skip it.
   Apply the same [caller status rule](#report-a-failure) for `$?`.
1. Verify that the current function skips every operation that depends
   on the failed call.

Never use `Write-Error -ErrorAction 'Stop'` because that can stop the
caller's script.

### Create an error record

For each new error, supply a localized message, its unique ID for **ErrorId**,
and the object that caused the error for **TargetObject**. Specify the
category with **Category** on `Write-Error` or **ErrorCategory** on
`New-ErrorRecord`.

Use the project's declared dependencies, even if a module is missing from
the local session.

- With _DscResource.Common_, use `New-ErrorRecord` for all exception types.
  Use `New-Exception` by default for its **Exception** parameter.
- Without _DscResource.Common_, use
  `[System.Management.Automation.ErrorRecord]::new(...)` with
  `[System.Exception]::new(...)` by default.

Preserve a specific exception type when the command's help, tests, or
callers require it. For example, if a caller uses
`catch [System.InvalidOperationException]`, use
`New-InvalidOperationException -PassThru`. If no helper returns the
required type, use the type's .NET constructor.

When adding context to a caught error, pass `$_` to the helper's
**ErrorRecord** parameter or `$_.Exception` to the constructor as the inner
exception. Verify that the caller receives the required exception type.

### Validate a parameter

In `[ValidateScript()]`, return `$false` for the default validation message.
Reserve `throw` for a custom localized message in the validation script.

## Class-based and MOF-based DSC resources

If the resource cannot determine or enforce the desired state, stop the
operation. In projects that depend on _DscResource.Common_, use the
helper that describes the failure.

- `New-ArgumentException` for an invalid argument.
- `New-InvalidDataException` for invalid data.
- `New-InvalidOperationException` for an operation that cannot complete.
- `New-InvalidResultException` for an invalid result.
- `New-NotImplementedException` for an operation that is not implemented.
- `New-ObjectNotFoundException` for a missing object.

In projects without _DscResource.Common_, throw an appropriate .NET
exception in a DSC class method. In an advanced `*-TargetResource`
function, use `$PSCmdlet.ThrowTerminatingError($errorRecord)`.

Follow [Required calls](#required-calls). In `catch`,
report the failure with a localized message. Pass `$_` to **ErrorRecord**
when the helper accepts it. Ensure that no dependent operation runs after
the failure.
