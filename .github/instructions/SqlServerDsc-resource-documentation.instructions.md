---
description: Documentation requirements for SqlServerDsc resources.
applyTo: "source/DSCResources/**/README.md,source/DSCResources/**/*.schema.mof,source/Classes/020.*.ps1,source/Examples/Resources/**/*.ps1"
---

# _SqlServerDsc_ resource documentation

Write for users who are familiar with _SQL Server_. Use "SQL Server
instance" for the database instance that the resource manages or
connects to.

## Standard wording for requirements

Use these sentences only for requirements that apply to the resource.
Replace `{version}` with the minimum supported version.

- The target node must run _Windows Server_ {version} or later.
- The target instance must run _SQL Server Database Engine_ {version} or later.
- The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
  installed.

## Link to open issues

For a class-based resource, include this link under `## Known issues`.
Replace `{ResourceName}` with the class name.

<!-- markdownlint-disable MD013 -->

```markdown
All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+{ResourceName}).
```

<!-- markdownlint-enable MD013 -->
