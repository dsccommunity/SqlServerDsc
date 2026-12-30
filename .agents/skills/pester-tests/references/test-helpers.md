# Test helpers

Justify each helper independently. Compare each proposed or existing call
with the inline code in that test or CI pipeline. A previous justification
applies only to the helper it describes.

## Propose a new test helper

First, [check for a public command](#scope-and-placement).

The approval process applies only to creating a new local or shared test
helper. For each proposal, name the affected files and show the inline
code beside the proposed call. Explain what becomes clearer in each
scenario and which details remain visible in the test.

Ask the user to approve that specific helper. If the user declines,
keep the code inline.

## Implement or review a test helper

Apply the [readability and approval rules](../SKILL.md#test-readability)
to local and shared helpers. Recommend inlining any call that hides the
behavior under test.

For example, if two files test the same command, repeat the call and
its result checks in each `It` block. Keep the values that determine the
outcome visible in the test.

### Justify the helper in comment-based help

For each helper you create or keep, write the justification in `.NOTES`
from the perspective of someone reading the test or CI pipeline.

1. Identify what the reader needs to understand at the call site.
1. Explain how specific inline steps make that harder to understand.
1. Show how the helper's name, arguments or result make it easier.

Use one to five sentences. Add detail only when it makes the readability
benefit clearer. Fill in the placeholders from your comparison.

```powershell
    .NOTES
        Writing <steps> inline would make <reader's task> harder because
        <reason>. The call makes <detail> clear through <name, arguments
        or result>.
```

During review, verify that the explanation still fits each call.

### Scope and placement

Before proposing or keeping a helper, check the module and its dependencies
for a public command that performs the same operation. If one exists, call
it directly. If a task users perform in production has no public command,
create one during implementation or report the gap during review.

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
