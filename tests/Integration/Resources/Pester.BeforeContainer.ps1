<#
    .SYNOPSIS
        Provides setup and cleanup for resource integration tests that use the LCM.

    .DESCRIPTION
        Pester defines both script blocks before the test file's BeforeAll runs.
        The test file sets the friendly name before it dot-sources the setup
        block. This keeps the configuration data and functions in the test scope.

        Set the values that the configuration reads before you call the setup
        block. ConfigurationSuffix changes only the configuration file name.

    .EXAMPLE
        BeforeAll {
            $script:dscResourceFriendlyName = 'SqlDatabase'

            . $initializeResourceTest
        }

        AfterAll {
            . $restoreResourceTest
        }

    .EXAMPLE
        . $initializeResourceTest -ConfigurationSuffix '_Default'

        For SqlRS, this loads DSC_SqlRS_Default.config.ps1.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'The resource test files use both script blocks.')]
param ()

BeforeAll {
    $script:testEnvironment = $null

    $initializeResourceTest = {
        param
        (
            [Parameter()]
            [System.String]
            $ConfigurationSuffix = ''
        )

        $script:moduleName = 'SqlServerDsc'
        $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

        $testEnvironmentParameters = @{
            DSCModuleName   = $script:moduleName
            DSCResourceName = $script:dscResourceName
            ResourceType    = 'Mof'
            TestType        = 'Integration'
        }

        $script:testEnvironment = Initialize-TestEnvironment @testEnvironmentParameters

        $configFileName = "$($script:dscResourceName)$ConfigurationSuffix.config.ps1"
        $configFile = Join-Path -Path $PSScriptRoot -ChildPath $configFileName
        . $configFile
    }

    $restoreResourceTest = {
        if ($null -ne $script:testEnvironment)
        {
            # SQL Server Setup adds the SQLPS directory to the machine module path.
            $keepModulePath = $env:TEST_SMO_PROVIDER -eq 'SQLPS' -and $script:dscResourceFriendlyName -eq 'SqlSetup'
            Restore-TestEnvironment -TestEnvironment $script:testEnvironment -KeepNewMachinePSModulePath:$keepModulePath
        }
    }
}
