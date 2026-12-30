# Test helpers

## Propose a new test helper

The approval process applies only to creating a new local or shared test
helper. For each proposal, name the affected files and show the inline
code beside the proposed call. Explain what becomes clearer in each
scenario and which details remain visible in the test.

Ask the user to approve that specific helper. If the user declines,
keep the code inline.

## Implement or review a test helper

Apply the [readability and approval rules](../SKILL.md#test-readability)
to local and shared helpers. Compare each call with the inline version.
Recommend inlining any call that hides the behavior under test.

For example, if two files test the same command, repeat the call and
its result checks in each `It` block. A helper can construct a synthetic
binary file when the byte layout would obscure the test. Keep the values
that determine the outcome visible in the test.

### Scope and placement

For a task users perform in production, call the public command directly.
If the command is missing, create it during implementation or report it
during review.

Search existing helpers and tests for the same operation. Use the file
count only to decide placement. Keep the helper local unless sharing it
improves readability in at least two test files that need it now. Extract
only the common implementation details and use the helper in those files.

### Naming and unattended execution

Prefix the noun of each local or shared helper with `Mock`, as in
`New-MockObjectData`, even if it does not call the _Pester_ `Mock`
command. Reserve the `CI` noun prefix for commands that prepare agents
or collect CI logs.

Omit `SupportsShouldProcess`, `ConfirmImpact`, `ShouldProcess()`,
`ShouldContinue()` and any **Force** switch used only to bypass prompts.
Pass **Force** or `-Confirm:$false` to the commands the helper calls
when needed to prevent prompts.
