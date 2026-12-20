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

## Integration shared setup

_Pester_ loads `tests/Integration/Pester.BeforeContainer.ps1`
before it discovers each integration test file. Put dependency setup and
checks that all integration tests need in this shared script.

_Pester_ also loads `tests/Integration/Commands/Pester.BeforeContainer.ps1`
before it discovers each command integration test file. Put dependency setup and
checks that all **public command** integration tests need in this shared
script.

## Integration test headers

Every new integration test file must begin with the header template for its
test type, before the first `Describe` block. In both new and existing files,
extend the header with any setup or cleanup the test requires.

### DSC v3 resource header

When creating an integration test for a DSC v3 resource,
call the Skill tool with "dscv3-integration-tests".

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

## Public Commands

The `BeforeAll` block in `tests/Integration/Commands/Pester.BeforeContainer.ps1`
sets `$script:moduleName` and imports module being tested before each command
test file runs. Keep the import in that shared script. Reloading the module with
**-Force** or unloading it in `AfterAll` breaks class type comparisons.
