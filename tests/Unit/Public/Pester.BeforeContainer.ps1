<#
    .SYNOPSIS
        Imports SqlServerDsc for tests of public commands.

    .DESCRIPTION
        Sets the module for Pester commands before the test file runs.

    .EXAMPLE
        Invoke-Pester -Path 'tests/Unit/Public'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Reloading or unloading SqlServerDsc changes PowerShell class identities.
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}
