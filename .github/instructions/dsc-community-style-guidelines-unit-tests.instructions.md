---
description: Guidelines for writing and maintaining unit tests using Pester.
applyTo: "tests/[Uu]nit/**/*.[Tt]ests.ps1"
---

# Unit Tests Guidelines

When you write, update or review unit tests, invoke `pester-unit-tests`.

- For localized strings, get the expected text with
  `InModuleScope -ScriptBlock { $script:localizedData.Key }`. Format it with
  the test inputs as needed. This applies to wildcard matches in
  `Should-Throw` too. If a mock supplies the error text, compare against
  the mock's value.
- Mock files: Use `$TestDrive` variable (path to the test drive)
- All public commands require parameter set validation tests

## Test Setup Requirements

Start each new unit test file with this header before the first `Describe`
block. Include `BeforeAll` only if the file needs additional setup and
`AfterAll` only if it needs additional cleanup. Omit empty blocks.

```powershell
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {}

AfterAll {}
```

### Class unit tests

Use the same structure for all PowerShell classes, including class-based
DSC resources.

- Put constructor and property tests in `Describe 'ClassName'`.
- Give each method under test one `Describe` block named and tagged like
  `Describe 'ClassName\MethodName()' -Tag 'MethodName'`. Add new scenarios
  as `Context` blocks inside the existing method block.
- If a scenario covers several methods, put each method's checks in its
  own block. Share case data in a file-level `BeforeDiscovery` block and
  common setup in a file-level `BeforeAll` block.

### MOF resource unit tests

Put each test in `tests/Unit/DSCResources/DSC_{Name}.Tests.ps1`.
The folder's `Pester.BeforeContainer.ps1` imports _SqlServerDsc_ and the
SQL command stubs. Use `Get-Module` to get the `ModuleBase` of the loaded
_SqlServerDsc_ module.

In the test file's `BeforeAll` block, import the resource and set the
_Pester_ defaults before any file-specific mocks. Use the module name
with its `DSC_` prefix. For example, use this block in `DSC_SqlAG.Tests.ps1`.

<!-- markdownlint-disable MD013 -->
```powershell
BeforeAll {
    $dscResourceName = 'DSC_SqlAG'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}
```
<!-- markdownlint-enable MD013 -->

Save the imported module in `$script:resourceModule` so the folder's
`AfterAll` block can remove it. Shared cleanup also removes the SQL
command stub module. SMO types remain in the PowerShell session.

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
