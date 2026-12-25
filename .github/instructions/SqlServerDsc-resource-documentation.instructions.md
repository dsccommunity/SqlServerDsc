---
description: Write and review DSC resource and parameter descriptions.
applyTo: "source/DSCResources/**/README.md,source/DSCResources/**/*.schema.mof,source/Classes/020.*.ps1,source/Examples/Resources/**/*.ps1"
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

Assume the user reads only the entry for the parameter they want to set.
Write a short paragraph in complete sentences. Start with what the user
can do with the parameter. Explain which values and units they can use
and what happens if they omit it.

Connect each condition to the action it requires or the result it causes.
If a rule applies only when the user creates or updates a resource, say
when it applies. Name each required or mutually exclusive parameter in
every affected entry, even if the resource description explains the choice.

Read each entry as one paragraph without the parameter heading. Can the
user choose a valid value and tell which other parameters to supply or omit?

## Editorial consistency across resource documentation

- Apply ASD-STE100 Simplified Technical English to resource descriptions,
  parameter help, and example descriptions. Use the same term for the same
  concept throughout.
- Address the user directly. Use the active voice. Give one instruction
  at a time and explain its effect in the same paragraph.
- Use "target node" for the computer running the resource and "SQL Server
  instance" for the database instance it manages or connects to. Identify
  each service account by the service it runs.
- Place `## Requirements` before the task sections. Name each task section
  after what the user wants to do. Finish with `## Known issues` followed by
  `## Known error messages` when applicable.
- For a class-based resource, list critical issues under `## Known issues`.
  Include this link and replace `{ResourceName}` with the class name.

  <!-- markdownlint-disable MD013 -->

  ```markdown
  All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+{ResourceName}).
  ```

  <!-- markdownlint-enable MD013 -->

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

- What must be in place before the user applies the configuration? List
  the dependencies for that scenario.
- Which settings should the user choose? Explain which settings require or
  exclude each other. When a default affects that choice, describe what
  happens if the user omits the setting.
- What outcome should the user expect? Describe any steps they must complete
  themselves before or after DSC runs.
- How can the user recognize and correct a common mistake? Put the corrective
  action alongside the symptom or error message.

## Document permissions using the principle of least privilege

For each operation, identify the account that performs it. Check the
resource implementation and the official product documentation to determine
the minimum permissions and the narrowest scope that supports the operation.

- Name each permission, the account that needs it, and where to grant it.
  Distinguish initial setup from routine checks and later changes.
- Recommend a privileged role only if the operation requires membership.
  If a broader permission also works, explain when an existing grant is
  sufficient without recommending that users grant it.
- If you cannot verify the minimum permissions, describe what the account
  must be able to do. Do not guess which permissions or roles it needs.

Ask **"Would a user following this guidance grant more permissions than
the resource requires?"**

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
