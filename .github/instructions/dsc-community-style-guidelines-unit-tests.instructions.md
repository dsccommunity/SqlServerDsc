---
description: Guidelines for writing and maintaining unit tests using Pester.
applyTo: "tests/[Uu]nit/**/*.[Tt]ests.ps1"
---

# Unit Tests Guidelines

- For localized strings, get the expected text with
  `InModuleScope -ScriptBlock { $script:localizedData.Key }`. Format it with
  the test inputs as needed. This applies to wildcard matches in
  `Should-Throw` too. If a mock supplies the error text, compare against
  the mock's value.
- Mock files: Use `$TestDrive` variable (path to the test drive)
- All public commands require parameter set validation tests

## Test Setup Requirements

Every new unit test file must begin with the following header template,
before the first `Describe` block. In both new and existing files, extend the
header with any setup or cleanup the test requires.

- Load stub types referenced by module classes before importing the module.
- If setup changes an existing environment variable, restore its previous
  value in `AfterAll`.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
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

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
}
```

## Required Test Templates

### Parameter Set Validation
Adapt it to the command and module under test.

Single parameter set:
```powershell
It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
    @{
        ExpectedParameterSetName = '{ParameterSetName}' # e.g. __AllParameterSets
        ExpectedParameters = '[-Parameter1] <Type> [-Parameter2] <Type> [<CommonParameters>]'
    }
) {
    $result = (Get-Command -Name 'CommandName').ParameterSets |
        Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
        Select-Object -Property @(
            @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
            @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
        )
    $result.ParameterSetName | Should-Be $ExpectedParameterSetName
    $result.ParameterListAsString | Should-Be $ExpectedParameters
}
```

Multiple parameter sets: Use same pattern with multiple hashtables in `-ForEach` array.

### Parameter Properties
```powershell
It 'Should have ParameterName as a mandatory parameter' {
    $parameterInfo = (Get-Command -Name 'CommandName').Parameters['ParameterName']
    $parameterInfo.Attributes.Mandatory | Should-BeTrue
}
```
