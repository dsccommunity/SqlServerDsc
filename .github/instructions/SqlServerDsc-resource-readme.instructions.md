---
description: Write and review DSC resource READMEs from the user's perspective.
applyTo: "source/DSCResources/**/README.md"
---

# DSC resource READMEs

Write for someone preparing a DSC configuration who knows DSC and _SQL Server_
but has never read the resource's source code.

## Organize guidance around user tasks

Start with what the resource manages and when to use it. For each scenario,
answer the questions that affect how the user configures the resource.

- What must be in place before applying the configuration? List dependencies
  and specify which account needs each permission and when.
- Which settings should the user choose? Explain what happens if they omit an
  optional parameter when the default affects that choice.
- What outcome should the user expect? Describe any steps they must complete
  themselves before or after DSC runs.
- How can the user recognize and correct a common mistake? Put the corrective
  action alongside the symptom or error message.

## Explain the consequences of limitations

For each limitation or technical detail, ask **"What should the user do
differently as a result of knowing this?"**

State when the limitation applies, how it affects the outcome, and what the
user can do. Leave internal control flow and design decisions in developer
documentation.

For example, if the resource only checks for the presence of a few tables,
explain what the user must verify before connecting to a restored catalog.
Name the tables in the permission requirements if the user needs those names
to grant access.

## Review each paragraph

Ask "What would the user lose if I removed this paragraph?" Keep it if it helps
the user choose or configure the resource, understand the expected outcome,
avoid a mistake, or resolve a problem. Otherwise, remove it.
