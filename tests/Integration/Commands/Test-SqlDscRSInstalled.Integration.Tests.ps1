[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Test-SqlDscRSInstalled' {
    Context 'When testing if a specific Reporting Services instance exists' -Tag @('Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
        It 'Should return $false for a non-existing instance' {
            # We'll test with a fake instance name that we know doesn't exist.
            $result = Test-SqlDscRSInstalled -InstanceName 'FAKE_RS_INSTANCE'

            $result | Should-BeFalse
        }
    }

    Context 'When testing if a specific Reporting Services instance exists' -Tag @('Integration_SQL2017_RS', 'Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should return $true for an existing instance' {
            # We'll test with a real instance name that we know exists.
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeTrue
        }
    }

    Context 'When testing if a specific Reporting Services instance exists' -Tag @('Integration_PowerBI') {
        It 'Should return $true for an existing instance' {
            # We'll test with a real instance name that we know exists. cSpell:ignore PBIRS
            $result = Test-SqlDscRSInstalled -InstanceName 'PBIRS'

            $result | Should-BeTrue
        }
    }
}
