# Requirements

## Instruction selection

Before you create, change, review, or test a file, check the `applyTo` patterns
in the YAML front matter of each `.github/instructions/*.instructions.md` file.
Match the path relative to the repository root against each glob. Treat commas
outside braces as pattern separators.

Read and follow all matching instructions, including those with `applyTo: "**"`.
If instructions conflict, _SqlServerDsc_ rules take precedence over general
project rules.

## Unit test scope

When you write, update, or review unit tests or their acceptance criteria,
call the Skill tool with "pester-unit-tests".

## Issue tracker

Issues (tickets) are tracked as GitHub issues in repository `dsccommunity/SqlServerDsc`.
