# Instruction rationale

## Error handling

An [elevation check][check] can fail and still let the calling function change
state. The [error handling instructions][errors] explain how to stop
dependent work and let the caller decide whether to continue.

[errors]: ./dsc-community-style-guidelines-error-handling.instructions.md
[check]: https://github.com/dsccommunity/SqlServerDsc/pull/2125
