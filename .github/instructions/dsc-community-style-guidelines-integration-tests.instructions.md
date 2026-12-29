---
description: Guidelines for implementing integration tests for commands and DSC resources.
applyTo: "tests/[iI]ntegration/**/*.[iI]ntegration.[tT]ests.ps1,tests/[iI]ntegration/[rR]esources/*.[cC]onfig.ps1"
---

# Integration Tests Guidelines

## Requirements

- Put command tests in
  `tests/Integration/Commands/{CommandName}.Integration.Tests.ps1`.
- Every DSC resource requires an integration test that applies a DSC
  configuration through the Local Configuration Manager (LCM). Place it in
  `tests/Integration/Resources/DSC_{ResourceFriendlyName}.Integration.Tests.ps1`.
- For each new class-based resource, add a [DSC v3 integration test](#dsc-v3-resource-header)
  as well as the LCM test. For other resources, DSC v3 coverage is optional.
- By default, group all scenarios in a DSC resource integration test file
  under one `Describe` block.
- No mocking - real environment only
- Cover all scenarios and code paths
- Use `Get-ComputerName` for computer names in CI
- Avoid matching exception messages with `-ExceptionMessage` in `Should-Throw`
  assertions
- Run integration tests only in CI.
- Call commands with `-Force` parameter where applicable (avoids prompting).
- Use `-ErrorAction 'Stop'` on commands so failures surface immediately

## LCM configurations

Define one named `Configuration` per scenario in
`tests/Integration/Resources/DSC_{ResourceFriendlyName}.config.ps1`.
Use `DSC_{ResourceFriendlyName}_{Scenario}_Config`, for example
`DSC_SqlAuditSpecification_Create_Config`. Each configuration declares
the properties for that scenario. Put shared node settings in
`ConfigurationData`.

When scenarios share the same test steps, pair each **ConfigurationName**
with its expected results in `BeforeDiscovery`. Use `Context -ForEach` to
run the steps for each case. Compile the selected configuration with
`& $ConfigurationName @configurationParameters` in the test. Keep scenario
selection in the test data so each configuration can compile on its own.

In _Windows PowerShell_ LCM tests, match the assertion to the
`Test-DscConfiguration` parameters.

- With **ReferenceConfiguration**, check the Boolean `InDesiredState`
  property with `Should-BeTrue` or `Should-BeFalse`.
- Without **ReferenceConfiguration** or **Detailed**, compare the returned
  string with `Should-Be 'True'` or `Should-Be 'False'`. Casting either
  nonempty string to `[System.Boolean]` returns `$true`.

## Integration test headers

In each new `*.Integration.Tests.ps1` file, put the header for its test type
before the first `Describe` block.

### DSC v3 resource header

When creating or updating a DSC v3 resource integration test, call the
Skill tool with "dscv3-integration-tests". Cover each capability in the
built adapted resource manifest. For export, verify the scope, filters
and absence of credentials in the serialized configuration. Keep LCM
coverage for the same class.

### Class-based and MOF-based resources header

Replace `{ResourceFriendlyName}` with the resource name without the `DSC_`
prefix. Set the friendly name in both `BeforeDiscovery` and `BeforeAll`.
During discovery, _Pester_ uses the resource names to build the suite
title and test cases.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = '{ResourceFriendlyName}'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = '{ResourceFriendlyName}'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}
```

### Public command header

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()
```
