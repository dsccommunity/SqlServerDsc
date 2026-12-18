<#
    .SYNOPSIS
        Imports SqlServerDsc for command integration tests.

    .DESCRIPTION
        Pester runs this BeforeAll block once for each selected command test
        file, before the file's own BeforeAll block.

    .EXAMPLE
        When CI runs Set-SqlDscTraceFlag.Integration.Tests.ps1, the file uses
        $script:moduleName to set the default module for InModuleScope.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}
