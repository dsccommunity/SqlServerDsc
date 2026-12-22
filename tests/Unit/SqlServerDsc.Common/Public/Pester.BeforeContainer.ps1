<#
    .SYNOPSIS
        Imports SqlServerDsc.Common for its public command tests.

    .DESCRIPTION
        Finds the submodule in the built SqlServerDsc module. Tests that
        import a SQL module stub must remove it in their own AfterAll block.

    .EXAMPLE
        Invoke-Pester -Path 'tests/Unit/SqlServerDsc.Common/Public'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
BeforeAll {
    $script:subModuleName = 'SqlServerDsc.Common'
    $parentModule = Get-Module -Name 'SqlServerDsc' -ListAvailable |
        Select-Object -First 1

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    Import-Module -Name "$($parentModule.ModuleBase)/Modules/$script:subModuleName" -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:subModuleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:subModuleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:subModuleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:subModuleName
}

AfterAll {
    Get-Module -Name $script:subModuleName -All | Remove-Module -Force
}
