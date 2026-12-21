# Instruction rationale

Files that end in `.instructions.md` contain path-specific instructions.
This README explains why those instructions apply.

## Stopping a calling function

`$PSCmdlet.ThrowTerminatingError()` stops the command that calls it. If the
calling function has `$ErrorActionPreference` set to `'Continue'`, that
function can continue after the failed command. Passing `-ErrorAction 'Stop'`
to the command does not always stop the calling function.

To stop the calling function, set `$ErrorActionPreference` to `'Stop'` in its
scope before the call. Restore the previous value after the call succeeds:

```powershell
$previousErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = 'Stop'
Assert-ElevatedUser -ErrorAction 'Stop'
$ErrorActionPreference = $previousErrorActionPreference
```

If the call fails, the function stops before it restores the value. The local
preference does not change the caller's preference.

A `try`/`catch` around the call can also catch a terminating error from
`$PSCmdlet.ThrowTerminatingError()`. In that case, the preference does not need
to be changed to catch that error, so there is no previous value to save or
restore. The `catch` block must handle the error and prevent any operations
that must not run after the failure. If a command can produce a
non-terminating error, use `-ErrorAction 'Stop'` to make that error catchable;
follow the project's preference rule for calls that use `-ErrorAction 'Stop'`.

For the original elevation check issue, see
[PR #2125](https://github.com/dsccommunity/SqlServerDsc/pull/2125).
