<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-FeatureFlag' -Tag 'TestFeatureFlag' {
    Context 'When no feature flags was provided' {
        It 'Should return $false' {
            Test-FeatureFlag -FeatureFlag $null -TestFlag 'MyFlag' | Should-BeFalse
        }
    }

    Context 'When feature flags was provided' {
        It 'Should return $true' {
            Test-FeatureFlag -FeatureFlag @('FirstFlag', 'SecondFlag') -TestFlag 'SecondFlag' | Should-BeTrue
        }
    }

    Context 'When feature flags was provided, but missing' {
        It 'Should return $false' {
            Test-FeatureFlag -FeatureFlag @('MyFlag2') -TestFlag 'MyFlag' | Should-BeFalse
        }
    }
}
