---
description: Guidelines for maintaining a clear and consistent changelog.
applyTo: "CHANGELOG.md"
---

# Changelog Guidelines

`CHANGELOG.md` also serves as the release notes. Write each entry so
readers can understand the change without opening the pull request or
the linked issue.

The diff for every pull request, including those that contain only chores,
must show a new or revised entry under Unreleased in `CHANGELOG.md`.
If the entry in the diff already describes the changes accurately,
keep it without adding a duplicate.

## Production changes

Write for module users. Briefly explain what changes for them, when it
applies and any action they need to take.

- Give each new command or resource a short entry. Name it and describe
  the task it helps users complete.
- Group related entries under a heading that names the task, such as
  "PowerShell commands for managing updates".
- For a fix, describe the symptom users saw and what they can expect now.
- Include implementation details only if they affect how users configure,
  operate or troubleshoot the module. Omit test coverage from feature
  descriptions.

## Chores

For maintenance work such as test, CI or tooling changes, a short sentence
that names the change is enough. For example, "Updated the CI image for
Windows tests."

## Format

- Follow the format and change types in
  [Keep a Changelog 1.0.0](https://keepachangelog.com/en/1.0.0/).
  Reuse existing sections.
- Link related issues in the form
  `[issue #<number>](https://github.com/<owner>/<repo>/issues/<number>)`.
- Keep list items in the same section together without blank lines.
