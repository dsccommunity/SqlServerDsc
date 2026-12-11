---
description: Guidelines for implementing integration tests for commands and DSC resources.
applyTo: "tests/[iI]ntegration/**/*.[iI]ntegration.[tT]ests.ps1"
---

# Integration Tests Guidelines

## Requirements
- Location Commands: `tests/Integration/Commands/{CommandName}.Integration.Tests.ps1`
- Every DSC resource requires an integration test that applies a DSC
  configuration through the Local Configuration Manager (LCM). Place it in
  `tests/Integration/Resources/{ResourceName}.Integration.Tests.ps1`.
- DSC v3 integration tests are optional additions to the required LCM test.
- No mocking - real environment only
- Cover all scenarios and code paths
- Use `Get-ComputerName` for computer names in CI
- Avoid matching exception messages with `-ExceptionMessage` in `Should-Throw`
  assertions
- Only run integration tests in CI unless explicitly instructed.
- Call commands with `-Force` parameter where applicable (avoids prompting).
- Use `-ErrorAction 'Stop'` on commands so failures surface immediately

## Integration Test Header

Every new integration test file must begin with the header template for its
test type, before the first `Describe` block. In both new and existing files,
extend the header with any setup or cleanup the test requires.

### Class-based and MOF-based resources tested with DSC configurations

Replace `{ModuleName}` with the module under test and
`{ResourceFriendlyName}` with the resource name without the `DSC_` prefix.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }

    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = '{ResourceFriendlyName}'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    # Need to define the variables here which will be used in Pester Run.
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

Replace every `{ModuleName}` placeholder with the name of the module under
test.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = '{ModuleName}'

    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

AfterAll {
}
```
