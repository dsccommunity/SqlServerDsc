---
description: Write and review DSC resource and parameter descriptions.
applyTo: "source/DSCResources/**/README.md"
---

# DSC resource documentation

Write for users who are familiar with DSC and _SQL Server_. They should be able
to configure, use, and troubleshoot the resource without reading or understanding
its source code.

## Where to write the description

- For MOF-based resources, write the description in the resource's `README.md`.
  Document individual parameters in the `.schema.mof` file.
- For class-based resources, write the description in the `.DESCRIPTION`
  section of the class's comment-based help. Document individual properties
  in the corresponding `.PARAMETER` sections.

The build uses the description for both the wiki and conceptual help. Make
sure the guidance still makes sense when Markdown formatting is removed.

## Make each parameter description self-contained

Assume the user reads only the entry for the parameter they are setting.
Explain what it controls, any value or unit constraints, and what happens
if they omit it. Distinguish creation from updates when the behavior differs.

Name required and mutually exclusive parameters in each affected entry.
Repeat these constraints even when the resource description explains how
to choose between the options.

Read each entry in isolation. Can the user choose a valid value and tell
which other parameters they must supply or omit?

## Editorial consistency across resource documentation

- Address the user directly. Use active voice and start actions with a verb.
- Use "target node" for the computer running the resource and "SQL Server
  instance" for the database instance it manages or connects to. Identify
  each service account by the service it runs.
- Place `## Requirements` before the task sections. Name each task section
  after what the user wants to do. Finish with `## Known issues` followed by
  `## Known error messages` when applicable.

### Standard wording for requirements

Give each independent prerequisite its own bullet. Reuse the wording below
only for requirements that apply to the resource. Replace `{version}` with
the minimum supported version.

- The target node must run _Windows Server_ {version} or later.
- The target instance must run _SQL Server Database Engine_ {version} or later.
- The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
  installed.

## Organize guidance around user tasks

Start with what the resource manages and when to use it. For each scenario,
answer the questions that affect how the user configures the resource.

- What must be in place before applying the configuration? List dependencies
  and specify which account needs each permission and when.
- Which settings should the user choose? Explain which settings require or
  exclude each other. When a default affects that choice, describe what
  happens if the user omits the setting.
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

## Review each paragraph

Ask "What would the user lose if I removed this paragraph?" Keep it if it helps
the user choose or configure the resource, understand the expected outcome,
avoid a mistake, or resolve a problem. Otherwise, remove it.
