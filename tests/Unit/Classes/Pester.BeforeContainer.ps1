<#
    .SYNOPSIS
        Imports SqlServerDsc for tests of classes.

    .DESCRIPTION
        Imports the SQL command stubs and sets the module for Pester commands.

    .EXAMPLE
        Invoke-Pester -Path 'tests/Unit/Classes'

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

    $mockStubPath = "$PSScriptRoot/../Stubs/SqlServerStub.psm1"
    $script:mockSqlStubModule = Import-Module -Name $mockStubPath -Global -PassThru -DisableNameChecking -ErrorAction 'Stop'

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}
