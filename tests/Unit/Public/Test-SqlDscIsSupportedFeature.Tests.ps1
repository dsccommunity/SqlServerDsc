[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsSupportedFeature' -Tag 'Public' {
    Context 'When the pipeline contains supported and unsupported features' {
        It 'Should return one Boolean per feature in input order' {
            $result = 'SQLENGINE', 'RS', 'PolyBaseCore' | Test-SqlDscIsSupportedFeature -ProductVersion 15

            $result.Count | Should-Be 3
            $result[0] | Should-BeTrue
            $result[1] | Should-BeFalse
            $result[2] | Should-BeTrue
        }
    }

    Context 'When testing a feature that is not specified as neither added or removed' {
        It 'Should return $true for major version <_>' -ForEach @(6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 999) {
            Test-SqlDscIsSupportedFeature -Feature 'SQLENGINE' -ProductVersion $_ | Should-BeTrue
        }
    }

    Context 'When a feature has been removed for the target major version' {
        It 'Should return $false' {
            Test-SqlDscIsSupportedFeature -Feature 'RS' -ProductVersion 14 | Should-BeFalse
        }
    }

    Context 'When a feature has been removed in a previous major version than target major version' {
        It 'Should return $false' {
            Test-SqlDscIsSupportedFeature -Feature 'RS' -ProductVersion 999 | Should-BeFalse
        }
    }

    Context 'When a feature has been remove in a newer major version than target major version' {
        It 'Should return $true' {
            Test-SqlDscIsSupportedFeature -Feature 'RS' -ProductVersion 13 | Should-BeTrue
        }
    }

    Context 'When a feature has been added in a newer major version than target major version' {
        It 'Should return $false' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseCore' -ProductVersion 14 | Should-BeFalse
        }
    }

    Context 'When a feature has been added for the target major version' {
        It 'Should return $true' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseCore' -ProductVersion 15 | Should-BeTrue
        }
    }

    Context 'When a feature has been added in a previous major version than target major version' {
        It 'Should return $true' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseCore' -ProductVersion 999 | Should-BeTrue
        }
    }

    Context 'When a feature is only supported by a specific major version' {
        It 'Should return $true for the supported major version' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseJava' -ProductVersion 15 | Should-BeTrue
        }

        It 'Should return $false for a newer major version' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseJava' -ProductVersion 16 | Should-BeFalse
        }

        It 'Should return $false for an older major version' {
            Test-SqlDscIsSupportedFeature -Feature 'PolyBaseJava' -ProductVersion 14 | Should-BeFalse
        }
    }

    Context 'When DQ, DQC, and MDS features are discontinued in SQL Server 2025 (17.x)' {
        It 'Should return $true for feature <Feature> on major version 16' -ForEach @(
            @{ Feature = 'DQ' }
            @{ Feature = 'DQC' }
            @{ Feature = 'MDS' }
        ) {
            Test-SqlDscIsSupportedFeature -Feature $Feature -ProductVersion 16 | Should-BeTrue
        }

        It 'Should return $false for feature <Feature> on major version 17' -ForEach @(
            @{ Feature = 'DQ' }
            @{ Feature = 'DQC' }
            @{ Feature = 'MDS' }
        ) {
            Test-SqlDscIsSupportedFeature -Feature $Feature -ProductVersion 17 | Should-BeFalse
        }

        It 'Should return $false for feature <Feature> on major version 999 (future version)' -ForEach @(
            @{ Feature = 'DQ' }
            @{ Feature = 'DQC' }
            @{ Feature = 'MDS' }
        ) {
            Test-SqlDscIsSupportedFeature -Feature $Feature -ProductVersion 999 | Should-BeFalse
        }
    }
}
