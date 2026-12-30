<#
    .SYNOPSIS
        Sets up each unit test file.

    .DESCRIPTION
        Loads SMO stub types for discovery and removes the SQL command stubs
        after use. Prevents SqlServerDsc from loading the real SQL module.
        Each file gets its own copy of the parameter defaults.

    .EXAMPLE
        Invoke-Pester -Path 'tests/Unit'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

BeforeDiscovery {
    # SMO types stay in the PowerShell session after the tests finish.
    if (-not ('Microsoft.SqlServer.Management.Smo.Server' -as [System.Type]))
    {
        $typeParameters = @{
            Path = "$PSScriptRoot/Stubs/SMO.cs"
        }

        if ($PSEdition -eq 'Desktop')
        {
            # The Windows PowerShell compiler needs these references for DataTable.
            $typeParameters.ReferencedAssemblies = @('System.Data', 'System.Xml')
        }

        Add-Type @typeParameters
    }
}

BeforeAll {
    $script:previousSqlServerDscCI = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true
    $script:mockSqlStubModule = $null

    # Each file changes only its own copy, so AfterAll does not need to restore the caller's defaults.
    $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
}

AfterAll {
    $env:SqlServerDscCI = $script:previousSqlServerDscCI

    if ($script:mockSqlStubModule)
    {
        Remove-Module -ModuleInfo $script:mockSqlStubModule -Force
    }
}
