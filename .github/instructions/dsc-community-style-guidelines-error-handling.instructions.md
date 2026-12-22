---
description: Error handling in PowerShell commands, functions, and DSC classes.
applyTo: "source/**/*.ps1,source/*.psm1,source/Modules/**/*.psm1"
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

In functions and resources, use `try` and `catch` for required commands
and for .NET method calls that can fail.

- For a cmdlet or advanced function, use `-ErrorAction 'Stop'` to make
  non-terminating errors catchable. Without `try` and `catch`, the caller
  can continue after the command calls `$PSCmdlet.ThrowTerminatingError()`.
- If a call signals failure through a return value, check that value
  before starting dependent work.

Verify that after a failed call, the function or resource skips all
dependent work and emits no success result for that operation.

### Native executables

1. If the program uses nonzero success codes, run it in a child scope
   with `& { ... }`. Set `$PSNativeCommandUseErrorActionPreference` to
   `$false` inside the block before launch. The previous preference
   applies again when the block exits.
1. If launch fails, propagate the error in `catch`. Skip the exit code
   check because `$LASTEXITCODE` can still refer to the previous program.
1. Capture `$LASTEXITCODE` immediately after the program exits. If the
   code is outside the documented set of success codes, report the
   failure and skip dependent work.

## Public commands and private functions

The _current function_ is the advanced function you are writing or reviewing.
Decide what work it can safely complete after each failure. Its caller decides
whether to continue the calling script.

### Stop the current function

If the failure invalidates the entire operation or makes it unsafe to
continue, use `$PSCmdlet.ThrowTerminatingError($errorRecord)` to stop the
current pipeline. In `catch`, use `$PSCmdlet.ThrowTerminatingError($_)`
to report the original error.

A `return` in `begin` still allows `process` and `end` to run. Never use
`Write-Error -ErrorAction 'Stop'` because that can stop the caller's script.

### Report a non-terminating error

If only one independent item fails, report the error and skip that item.

- If the caller checks `$?` immediately after the pipeline, use
  `$PSCmdlet.WriteError($errorRecord)` so the caller sees `$false`.
  In `catch`, use `$PSCmdlet.WriteError($_)`.
- If the caller does not depend on `$?`, you can also use `Write-Error`
  or, in `catch`, `Write-Error -ErrorRecord $_`. With `Write-Error`,
  `$?` can be `$true` after a failure.

By default, execution continues after either call.

- Use `return` to exit a function without named blocks.
- Use `return` in `process` to finish the current pipeline item.
- Use `continue` inside a loop to skip the current iteration.

Use `return` without a value to exit without emitting a result. Use
`return $null` only when the caller expects an explicit null item in
the pipeline.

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

## Class-based DSC resources

If the resource cannot determine or enforce the desired state, stop the
method and report a localized error to the caller.

With _DscResource.Common_, call the appropriate helper without
**PassThru**. Its terminating error stops the method unless the method
catches it. If `catch` finishes normally, execution continues after
`try` and `catch`.

- In `catch`, use a bare `throw` only if the error already includes a
  localized message from the module.
- Otherwise, call the helper with a localized message for the failed
  operation. Pass `$_` to **ErrorRecord** if the helper accepts it.

Choose the helper that describes the failure.

- `New-ArgumentException` for an invalid argument.
- `New-InvalidDataException` for invalid data.
- `New-InvalidOperationException` for an operation that cannot complete.
- `New-InvalidResultException` for an invalid result.
- `New-NotImplementedException` for an operation that is not implemented.
- `New-ObjectNotFoundException` for a missing object.

Without _DscResource.Common_, throw an appropriate .NET exception with
the localized message.
