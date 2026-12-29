---
description: Set up SqlServerDsc MOF resource unit tests.
applyTo: "tests/[Uu]nit/DSCResources/**/*.[Tt]ests.ps1"
---

# _SqlServerDsc_ MOF resource unit tests

The shared setup in `tests/Unit/DSCResources/Pester.BeforeContainer.ps1`
imports _SqlServerDsc_ and the SQL command stubs. Use `Get-Module` to find
the loaded module's `ModuleBase`.

In each test file's `BeforeAll` block, import the resource and set the
_Pester_ defaults before you define mocks. Save the imported module in
`$script:resourceModule` for shared cleanup. This example is for
`DSC_SqlAG.Tests.ps1`. For another resource, replace `DSC_SqlAG` with its
module name, including the `DSC_` prefix.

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

The shared `AfterAll` block removes the resource module and the SQL command
stub module. SMO types remain in the _PowerShell_ session.
