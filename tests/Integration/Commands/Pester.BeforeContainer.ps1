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
BeforeDiscovery {
    if ([System.String]::IsNullOrEmpty($env:TEST_CONFIGURATION))
    {
        throw 'Set TEST_CONFIGURATION to a valid category before running command integration tests.'
    }

    $sqlServerVersionByCategory = @{
        Integration_SQL2016           = '21.1.18256'
        Integration_SQL2017           = '21.1.18256'
        Integration_SQL2019           = '21.1.18256'
        Integration_SQL2022           = '22.2.0'
        Integration_SQL2022_Servicing = '22.2.0'
        Integration_SQL2025           = '22.4.5.1'
        Integration_PowerBI           = '22.2.0'
        Integration_SQL2017_RS        = '22.2.0'
        Integration_SQL2019_RS        = '22.2.0'
        Integration_SQL2022_RS        = '22.2.0'
    }

    $requiredVersion = $sqlServerVersionByCategory[$env:TEST_CONFIGURATION]

    if (-not $requiredVersion)
    {
        throw "Unknown command integration test category '$env:TEST_CONFIGURATION'. The environment variable TEST_CONFIGURATION must be one of: $($sqlServerVersionByCategory.Keys -join ', ')."
    }

    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'

    if ($env:TEST_SMO_PROVIDER -ne 'SQLPS')
    {
        Install-SqlServerModuleForCI -Version $requiredVersion -ErrorAction 'Stop'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'

    # Sampler can import SqlServerDsc before discovery installs the SQL module.
    if ($env:TEST_SMO_PROVIDER -ne 'SQLPS' -or $env:SQLPS_SETUP -ne 'true')
    {
        Import-SqlDscPreferredModule -ErrorAction 'Stop'
    }
}
