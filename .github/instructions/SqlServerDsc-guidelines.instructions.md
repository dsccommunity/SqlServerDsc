---
description: SqlServerDsc-specific guidelines for AI development.
applyTo: "**"
---

# SqlServerDsc Requirements

## Build & Test Workflow Requirements
- Never use VS Code task, always use PowerShell scripts via terminal, from repository root
- Run tests without coverage (wildcards allowed): `Invoke-PesterJob -Path '{tests filepath}' -SkipCodeCoverage`
- Run tests with coverage (wildcards allowed): `Invoke-PesterJob -Path '{tests filepath}' -EnableSourceLineMapping -FilterCodeCoverageResult '{pattern}'`
- Run QA tests: `Invoke-PesterJob -Path 'tests/QA' -SkipCodeCoverage`
- Never run integration tests locally

### SMO stubs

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

### Validate command examples

When you add or change a command example, follow the [SMO stub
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
compares its names. If it does, design commands, functions, and DSC resources
to work without knowing the target's collation in advance. Collations can
differ between instances and between databases on the same instance.

- Preserve the supplied name. Use the target's SMO collection indexer or
  select a comparer at runtime that respects the target's actual collation,
  regardless of which collation is configured.
- Do not use PowerShell's `-eq` or `-ceq` to compare SQL object names when
  the comparison depends on collation. Both operators use fixed rules for
  case sensitivity.
- Verify the same lookup under both case-sensitive and case-insensitive
  collations. If the command accepts pipeline input, verify both targets
  in the same pipeline.

For example, if only `MyObject` exists, a lookup for `myobject` must find
it under a case-insensitive collation and find no match under a
case-sensitive collation.

## Testing CI Environment
- Database Engine: instance `DSCSQLTEST`
- Reporting Services: instance `SSRS`
- Power BI Report Server: instance `PBIRS`

## Tests Requirements

- Integration tests:
  - Use `Connect-SqlDscDatabaseEngine` for SQL Server DB session, and always with correct CI credentials
  - Test config: tests/Integration/Commands/README.md and tests/Integration/Resources/README.md
  - Integration test script files must be added to a group within the test stage in ./azure-pipelines.yml.
    - Choose the appropriate group number based on the required dependencies

### DSC v3 export tests

For _Database Engine_ resources, check that **Protocol** and **Port** are
empty in both filtered and unfiltered exports. Verify ports that the
resource manages separately from the port used to connect.

### Shared test helpers

Apply the [Pester criteria][helpers] when adding or reviewing a shared
test helper. Define shared test helpers as functions in
`tests/TestHelpers/CommonTestHelper.psm1`. Check for an existing function
before adding one.

Keep CI commands that prepare agents, run test suites or collect test logs
in the same module. Tests and pipelines import the module and call its
functions directly.

[helpers]: ../../.agents/skills/pester-tests/SKILL.md#test-helpers

## Unit tests

- Use the [SMO stubs](#smo-stubs) for SQL Server Management Objects.
  Add missing types to `SMO.cs`. Never mock SMO types.
- The shared setup loads SMO types during discovery. You can use them in
  the test file's `BeforeDiscovery`, 'BeforeAll' or 'AfterAll' blocks, and
  inside the test file's blocks.

### File Organization
- Class resources: `tests/Unit/Classes/{Name}.Tests.ps1`
- Public commands: `tests/Unit/Public/{Name}.Tests.ps1`
- Private functions: `tests/Unit/Private/{Name}.Tests.ps1`
