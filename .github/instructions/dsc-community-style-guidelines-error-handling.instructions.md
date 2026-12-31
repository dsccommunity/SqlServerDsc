---
description: Error handling in PowerShell functions and classes.
applyTo: "source/**/*.ps1,source/*.psm1,source/Modules/**/*.psm1"
---

# Error handling

## Ignoring errors

- Never leave a `catch` block empty.
- Suppress non-terminating errors only if the caller can safely ignore
  all of them. Use `-ErrorAction 'SilentlyContinue'` for PowerShell
  functions. In _Windows PowerShell 5.1_, passing `-ErrorAction 'Ignore'`
  to a function that calls `Write-Error` can cause a `NotSupportedException`.
- If a lookup reports a missing object as its only non-terminating error,
  keep the call in `try` and propagate terminating read failures in `catch`.
- If a call can report both expected and unexpected non-terminating errors,
  use `-ErrorAction 'Stop'` to make them catchable.
- In `catch`, handle only the expected failure. Document why it is safe to
  continue. Propagate unexpected errors.

## Required calls

In functions and resources, use `try` and `catch` for required commands
and for .NET method calls that can fail.

- For a cmdlet or advanced function, use `-ErrorAction 'Stop'` to make
  non-terminating errors catchable. Without `try` and `catch`, the caller
  can continue after the command calls `$PSCmdlet.ThrowTerminatingError()`.
  **ErrorVariable** collects errors but cannot replace `try` and `catch`.
- If a call signals failure through a return value, check that value
  before starting dependent work.

After a failed call, skip all dependent work. Return no result for the
failed operation except when a
[`Test-*` function fails](#when-a-test-function-fails).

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

## Check the error contract

For functions and class methods, check the available help and how
callers use the exception type, `FullyQualifiedErrorId`, category, and target
object. Preserve the details callers rely on without changing which work
stops after a failure.

PowerShell can wrap a .NET method exception in `MethodInvocationException`.
A typed `catch` can match the underlying exception. If a caller relies on a
specific exception type, reproduce the failure and verify that the caller's
typed `catch` handles it.

## Error messages

When you build an error message, omit passwords and other values the
code knows are secret. Do not scan error text for secrets or add filters
to mask them.

## Public commands and private functions

The _current function_ is the advanced function you are writing or reviewing.
Decide what work it can safely complete after each failure. Its caller decides
whether to continue the calling script.

Reuse the caught error when reporting the same failure. Create a new error
record for a distinct failure or to add context to a single failure.

### Scope each `try` block

Group calls in one `try` block when a failure in any of them requires the
same response and skips the same dependent work. Keep validation of the
results, deliberate error reporting and `$PSCmdlet.ShouldProcess()` outside
that block.

For example, catch a failed lookup and skip the current input. After a
successful lookup, handle a missing object separately. Inside the
`ShouldProcess()` block, protect the write and any required recovery.

For each `catch`, trace what runs next if the error is non-terminating.
Verify that the failed operation cannot reach dependent work and that
the next independent input can still run.

### Recovery and cleanup

If an operation fails, save its error before you try to restore state or
release resources. Verify each applicable outcome.

- If only the operation fails, report the original error unchanged.
- If only recovery or cleanup fails, report that error.
- If both fail, keep the original error record. Describe both failures
  in its `ErrorDetails` and preserve any recommended action.

### Stop the current function

If the failure invalidates the entire operation or makes it unsafe to
continue, use `$PSCmdlet.ThrowTerminatingError($errorRecord)` to stop the
current pipeline.

In `catch`, use `$PSCmdlet.ThrowTerminatingError($_)` to stop the current
pipeline. PowerShell can replace the command name in `FullyQualifiedErrorId`
with the current function's name, even when **ErrorId** stays the same.
Never use a bare `throw` to preserve that name. It can stop the caller's
script.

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

### When a test function fails

If an unexpected error prevents a `Test-*` function from completing a check,
call `$PSCmdlet.WriteError($_)` in `catch`, then `return $false`.

If the caller must distinguish a failed check from a negative result, call
the function with `-ErrorAction 'Stop'` in `try`. The error transfers control
to the caller's `catch` before the function can return `$false`.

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

If a caller uses `catch [System.InvalidOperationException]`, use
`New-InvalidOperationException -PassThru`. If no helper returns the
required type, use the type's .NET constructor.

When you create a record to add context to a caught error, pass `$_` to
the helper's **ErrorRecord** parameter or `$_.Exception` to the constructor
as the inner exception.

### Validate a parameter

In `[ValidateScript()]`, return `$false` for the default validation message.
Reserve `throw` for a custom localized message in the validation script.

## Class-based DSC resources

If the resource cannot determine the current state or enforce the desired
state, stop the method and report a localized error to the caller.
For example, a connection or access failure leaves the state unknown.
Never report the object as absent in that case.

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
- `New-ObjectNotFoundException` when an operation cannot proceed because
  a required object is missing.

Without _DscResource.Common_, throw an appropriate .NET exception with
the localized message.
