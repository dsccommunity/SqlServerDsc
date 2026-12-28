[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Import-SqlDscPreferredModule' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        # Store original environment variable value to restore later
        $script:originalSMODefaultModuleName = $env:SMODefaultModuleName

        # Get list of initially loaded modules to restore session state
        $script:initialModules = Get-Module | Where-Object { $_.Name -in @('SqlServer', 'SQLPS') }
    }

    AfterAll {
        # Restore original environment variable
        if ($null -ne $script:originalSMODefaultModuleName)
        {
            $env:SMODefaultModuleName = $script:originalSMODefaultModuleName
        }
        else
        {
            Remove-Item -Path 'env:SMODefaultModuleName' -ErrorAction 'SilentlyContinue'
        }

        # Clean up any modules that were imported during testing
        $currentModules = Get-Module | Where-Object { $_.Name -in @('SqlServer', 'SQLPS') }
        foreach ($module in $currentModules)
        {
            if ($module.Name -notin $script:initialModules.Name)
            {
                Remove-Module -Name $module.Name -Force -ErrorAction 'SilentlyContinue'
            }
        }
    }

    Context 'When importing the default preferred module' {
        BeforeEach {
            # Remove any SQL modules that might be loaded
            Get-Module -Name @('SqlServer', 'SQLPS') | Remove-Module -Force -ErrorAction 'SilentlyContinue'
        }

        It 'Should import a module without throwing' {
            $null = Import-SqlDscPreferredModule -ErrorAction 'Stop'
        }

        It 'Should import SqlServer module when available' {
            Import-SqlDscPreferredModule -ErrorAction 'Stop'

            $importedModule = Get-Module -Name @('SqlServer', 'SQLPS') | Select-Object -First 1
            $importedModule | Should-BeTruthy
            @('SqlServer', 'SQLPS') | Should-ContainCollection ($importedModule.Name)
        }
    }

    Context 'When using the Force parameter' {
        BeforeEach {
            # Remove any SQL modules that might be loaded
            Get-Module -Name @('SqlServer', 'SQLPS') | Remove-Module -Force -ErrorAction 'SilentlyContinue'
        }

        It 'Should import a module without throwing when using Force' {
            $null = Import-SqlDscPreferredModule -Force -ErrorAction 'Stop'
        }

        It 'Should reload module when Force is used' {
            # First import
            Import-SqlDscPreferredModule -ErrorAction 'Stop'
            $firstImport = Get-Module -Name @('SqlServer', 'SQLPS') | Select-Object -First 1

            # Force reimport
            Import-SqlDscPreferredModule -Force -ErrorAction 'Stop'
            $secondImport = Get-Module -Name @('SqlServer', 'SQLPS') | Select-Object -First 1

            $secondImport | Should-BeTruthy
            $secondImport.Name | Should-Be $firstImport.Name
        }
    }

    Context 'When specifying a preferred module name' {
        BeforeEach {
            # Remove any SQL modules that might be loaded
            Get-Module -Name @('SqlServer', 'SQLPS') | Remove-Module -Force -ErrorAction 'SilentlyContinue'
        }

        It 'Should import SQLPS when specifically requested' {
            # Skip if SQLPS is not available
            $sqlpsModule = Get-Module -Name 'SQLPS' -ListAvailable
            if (-not $sqlpsModule)
            {
                Set-ItResult -Skipped -Because 'SQLPS module is not available on this system'
                return
            }

            $null = Import-SqlDscPreferredModule -Name 'SQLPS' -ErrorAction 'Stop'

            $importedModule = Get-Module -Name 'SQLPS'
            $importedModule | Should-BeTruthy
            $importedModule.Name | Should-Be 'SQLPS'
        }

        It 'Should import SqlServer when specifically requested' {
            # Skip if SqlServer is not available
            $sqlServerModule = Get-Module -Name 'SqlServer' -ListAvailable
            if (-not $sqlServerModule)
            {
                Set-ItResult -Skipped -Because 'SqlServer module is not available on this system'
                return
            }

            $null = Import-SqlDscPreferredModule -Name 'SqlServer' -ErrorAction 'Stop'

            $importedModule = Get-Module -Name 'SqlServer'
            $importedModule | Should-BeTruthy
            $importedModule.Name | Should-Be 'SqlServer'
        }
    }

    Context 'When SMODefaultModuleName environment variable is set' {
        BeforeEach {
            # Remove any SQL modules that might be loaded
            Get-Module -Name @('SqlServer', 'SQLPS') | Remove-Module -Force -ErrorAction 'SilentlyContinue'
        }

        AfterEach {
            # Clean up environment variable after each test
            Remove-Item -Path 'env:SMODefaultModuleName' -ErrorAction 'SilentlyContinue'
        }

        It 'Should respect SMODefaultModuleName environment variable when set to SqlServer' {
            # Skip if SqlServer is not available
            $sqlServerModule = Get-Module -Name 'SqlServer' -ListAvailable
            if (-not $sqlServerModule)
            {
                Set-ItResult -Skipped -Because 'SqlServer module is not available on this system'
                return
            }

            $env:SMODefaultModuleName = 'SqlServer'

            $null = Import-SqlDscPreferredModule -ErrorAction 'Stop'

            $importedModule = Get-Module -Name @('SqlServer', 'SQLPS') | Select-Object -First 1
            $importedModule | Should-BeTruthy
            $importedModule.Name | Should-Be 'SqlServer'
        }
    }

    Context 'When the requested module is unavailable' {
        BeforeEach {
            # Remove any SQL modules that might be loaded
            Get-Module -Name @('SqlServer', 'SQLPS') | Remove-Module -Force -ErrorAction 'SilentlyContinue'
        }

        It 'Should use SQLPS as the fallback' -Skip:($env:TEST_SMO_PROVIDER -ne 'SQLPS') {
            Import-SqlDscPreferredModule -Name 'NonExistentSqlModule' -ErrorAction 'Stop'

            Get-Module -Name 'SQLPS' | Should-BeTruthy
        }

        It 'Should report an error if no provider matches the required version' {
            $originalVersion = $env:SMODefaultModuleVersion
            try
            {
                # Exclude the SQLPS fallback as well as the requested module.
                $env:SMODefaultModuleVersion = '999.999.999'
                $null = { Import-SqlDscPreferredModule -Name 'NonExistentSqlModule' -ErrorAction 'Stop' } |
                    Should-Throw -FullyQualifiedErrorId 'ISDPM0001,Import-SqlDscPreferredModule'
            }
            finally
            {
                $env:SMODefaultModuleVersion = $originalVersion
            }
        }
    }
}
