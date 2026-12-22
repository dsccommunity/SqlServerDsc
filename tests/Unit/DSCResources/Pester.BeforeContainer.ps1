<#
    .SYNOPSIS
        Prepares the built SqlServerDsc module for MOF resource unit tests.

    .DESCRIPTION
        Imports SqlServerDsc and the SQL command stubs. Each test file uses
        Get-Module to locate its resource in the loaded SqlServerDsc module.
        AfterAll removes the resource module saved in $script:resourceModule.

    .EXAMPLE
        Invoke-Pester -Path 'tests/Unit/DSCResources/DSC_SqlAG.Tests.ps1'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

BeforeAll {
    $script:resourceModule = $null

    # Reloading or unloading SqlServerDsc changes PowerShell class identities.
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $null = Import-Module -Name 'SqlServerDsc' -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $script:stubModuleName = Import-SqlModuleStub -PassThru
}

AfterAll {
    if ($script:resourceModule)
    {
        Remove-Module -ModuleInfo $script:resourceModule -Force
    }
}
