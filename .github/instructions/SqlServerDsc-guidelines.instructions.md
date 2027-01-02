---
description: SqlServerDsc-specific guidelines for AI development.
applyTo: "**"
---

# SqlServerDsc Requirements

## Build & Test Workflow Requirements

- Run _PowerShell_ scripts in a terminal from the repository root.
  Never use a _VS Code_ task.
- Run local unit and QA tests with `Invoke-PesterJob`. **Path** accepts
  wildcards. Use `tests/QA` for the QA suite.
  - Without coverage, use `-Path '{tests filepath}' -SkipCodeCoverage`.
  - For coverage, use `-Path '{tests filepath}' -EnableSourceLineMapping`
    with `-FilterCodeCoverageResult '{pattern}'`.
- Never run integration tests locally.

### SMO stubs

Add a type to `tests/Unit/Stubs/SMO.cs` only if a supported _SQL Server_
assembly provides that type. Verify its full name and the members the
code uses against the assembly.

To make a method return a value or throw for one test, override it on
that test's stub instance with `Add-Member -MemberType ScriptMethod -Force`.
For example, override `get_Item` on the login collection to simulate a
failed lookup. If the stub needs a call counter or a property to simulate
a failure, prefix its name with `Mock`.

Start a separate `pwsh` process for each run that uses the SMO stubs in
`tests/Unit/Stubs/SMO.cs`, including retries. An existing process keeps
the types it loaded before you changed the file.

## Naming
- Public commands: `{Verb}-SqlDsc{Noun}` format
- Private function: `{Verb}-{Noun}` format

## Documentation

Write all documentation in [ASD-STE100 Simplified Technical English][ste].
Keep identifiers, literal values, and quoted messages exactly as they appear
in the product.

Update `.build/README.md` only when you add, remove, or rename a script in
`.build/` or change its documented behavior. Keep each section specific to
one script in that directory.

[ste]: https://www.asd-ste100.org/

### Validate public command examples

When you add or change a public command example, follow the [SMO stub
instructions](#smo-stubs). In the new process, load the stubs with
`Add-Type` and run `Invoke-ScriptAnalyzer` on the command file with
`-Settings ./.vscode/analyzersettings.psd1`.

If `UseSyntacticallyCorrectExamples` reports a warning, check the example
against the command's parameter sets. The rule can fail to resolve SMO
types or identify parameters supplied through the pipeline.

If the example is valid and the warning persists, use
`SuppressMessageAttribute` to suppress the rule only on the affected
command. Explain the specific limitation in the justification.

## Resources

For _Database Engine_ resources, inherit from `SqlResourceBase` directly
or through a suitable subclass. Its constructor calls `ResourceBase` with
`$PSScriptRoot` and excludes the connection properties from comparison.
Use `base ()` when the immediate parent is `SqlResourceBase`. Reuse the
inherited connection properties, `Reasons` and `GetServerObject()`.

For _Database Engine_ exports, let `SqlResourceBase.ExportInstances()`
validate filters, discover instances and connect. In `ExportFromServer($server)`,
apply the resource keys on `$this` and return a `[System.Collections.Hashtable[]]`
with one set of safe DSC properties per match. The base class adds
**ServerName** and **InstanceName** before it calls `NewExportInstance()`.
Leave **Protocol**, **Port** and **Credential** empty.

## SQL Server Interaction

- Always prefer SMO over T-SQL.

### SQL object names

For each SQL object type, check whether a collation governs how SQL Server
compares its names. If it does, design functions and DSC resources
to work without knowing the target's collation in advance. Collations can
differ between instances and between databases on the same instance.

- Preserve the supplied name. Use the target's SMO collection indexer or
  select a comparer at runtime that respects the target's actual collation,
  regardless of which collation is configured.
- Do not use PowerShell's `-eq` or `-ceq` to compare SQL object names when
  the comparison depends on collation. Both operators use fixed rules for
  case sensitivity.
- Verify the same lookup under both case-sensitive and case-insensitive
  collations. If the function accepts pipeline input, verify both targets
  in the same pipeline.

For example, if only `MyObject` exists, a lookup for `myobject` must find
it under a case-insensitive collation and find no match under a
case-sensitive collation.

## Testing CI Environment
- Database Engine: instance `DSCSQLTEST`
- Reporting Services: instance `SSRS`
- Power BI Report Server: instance `PBIRS`

## Tests Requirements

Read the [project conventions][test-support] when you work on an approved
or existing shared test helper, CI agent preparation or log collection.

[test-support]: ../../tests/TestHelpers/README.md

### Integration tests in CI

Read `tests/Integration/Commands/README.md` or
`tests/Integration/Resources/README.md` for the test configuration.
Use `Connect-SqlDscDatabaseEngine` with the correct CI credentials for
_SQL Server_ sessions.

In `azure-pipelines.yml`, add each test file to the group that runs after
its prerequisites. Pass the ordered files and the job's tag directly to
the standard test task.

<!-- markdownlint-disable MD013 -->

```powershell
./build.ps1 -Tasks test -CodeCoverageThreshold 0 -PesterTag $(TEST_CONFIGURATION) -PesterPath $tests
```

<!-- markdownlint-enable MD013 -->

Keep installation steps that exercise the module in prerequisite or
installation tests. Keep expected state and assertions in the tests.
Let _Sampler_ and _Pester_ run the group, handle failures and write the
test results. Never add a separate runner or suite bootstrap.

### DSC v3 export tests

For _Database Engine_ resources, check that **Protocol** and **Port** are
empty in both filtered and unfiltered exports. Verify ports that the
resource manages separately from the port used to connect.

## Unit tests

- Use the [SMO stubs](#smo-stubs) for _SQL Server Management Objects_.
  Keep the stub type when you override a method on an instance.
- The shared setup loads SMO types during discovery. You can use them in
  the test file's `BeforeDiscovery`, 'BeforeAll' or 'AfterAll' blocks, and
  inside the test file's blocks.

### File Organization
- Class resources: `tests/Unit/Classes/{Name}.Tests.ps1`
- Public commands: `tests/Unit/Public/{Name}.Tests.ps1`
- Private functions: `tests/Unit/Private/{Name}.Tests.ps1`
