---
description: Guidelines for implementing integration tests for commands and DSC resources.
applyTo: "tests/[iI]ntegration/**/*.[iI]ntegration.[tT]ests.ps1"
---

# Integration Tests Guidelines

## Requirements

- Put command tests in
  `tests/Integration/Commands/{CommandName}.Integration.Tests.ps1`.
- Every DSC resource requires an integration test that applies a DSC
  configuration through the Local Configuration Manager (LCM). Place it in
  `tests/Integration/Resources/DSC_{ResourceFriendlyName}.Integration.Tests.ps1`.
- DSC v3 integration tests are optional additions to the required LCM test.
- No mocking - real environment only
- Cover all scenarios and code paths
- Use `Get-ComputerName` for computer names in CI
- Avoid matching exception messages with `-ExceptionMessage` in `Should-Throw`
  assertions
- Run integration tests only in CI.
- Call commands with `-Force` parameter where applicable (avoids prompting).
- Use `-ErrorAction 'Stop'` on commands so failures surface immediately

## Integration test headers

_Pester_ loads `tests/Integration/Pester.BeforeContainer.ps1`
before it discovers each integration test file. Put dependency setup and
checks that all integration tests need in this shared script.

Use the header for the test type before the first `Describe` block. Keep
file-specific discovery data in `BeforeDiscovery` close to where you use it.
Keep runtime setup in `BeforeAll` and cleanup in `AfterAll`.

### DSC v3 resources

When creating an integration test for a DSC v3 resource,
call the Skill tool with "dscv3-integration-tests".

### Class-based and MOF-based resources

Replace `{ModuleName}` with the module under test and
`{ResourceFriendlyName}` with the resource name without the `DSC_` prefix.
Define the resource names in both phases. Discovery uses them to name the
test suite and build test cases. The run phase uses them to load the
configuration.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = '{ResourceFriendlyName}'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:moduleName = '{ModuleName}'
    $script:dscResourceFriendlyName = '{ResourceFriendlyName}'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName).config.ps1"
    . $configFile
}

AfterAll {
    Restore-TestEnvironment -TestEnvironment $script:testEnvironment
}
```

### Commands

_Pester_ also loads `tests/Integration/Commands/Pester.BeforeContainer.ps1`
before it discovers each integration test file. Put dependency setup and
checks that all command integration tests need in this shared script.

The `BeforeAll` block in `tests/Integration/Commands/Pester.BeforeContainer.ps1`
sets `$script:moduleName` and imports _SqlServerDsc_ before each command test
file runs. Keep the import in that shared script. Reloading the module with
**-Force** or unloading it in `AfterAll` breaks class type comparisons.

Start each command test file with the following header. Add a local
`BeforeAll` only for setup specific to that file. Use `BeforeDiscovery`
for data needed during discovery, such as test cases for **-ForEach**.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()
```
