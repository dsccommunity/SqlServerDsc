[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-SqlServerUpdateApplicability' {
    It 'Should <MockOutcome> a <MockType> package on <MockBranch> with CU transition set to <MockTransition>' -ForEach @(
        @{ MockOutcome = 'allow'; MockBranch = 'Rtm'; MockType = 'Gdr'; MockTransition = $false; MockExpected = $true }
        @{ MockOutcome = 'reject'; MockBranch = 'Rtm'; MockType = 'CumulativeUpdateGdr'; MockTransition = $true; MockExpected = $false }
        @{ MockOutcome = 'allow'; MockBranch = 'Gdr'; MockType = 'CumulativeUpdate'; MockTransition = $true; MockExpected = $true }
        @{ MockOutcome = 'reject'; MockBranch = 'Gdr'; MockType = 'CumulativeUpdate'; MockTransition = $false; MockExpected = $false }
        @{ MockOutcome = 'reject'; MockBranch = 'CumulativeUpdate'; MockType = 'Gdr'; MockTransition = $false; MockExpected = $false }
        @{ MockOutcome = 'allow'; MockBranch = 'CumulativeUpdate'; MockType = 'CumulativeUpdateGdr'; MockTransition = $false; MockExpected = $true }
        @{ MockOutcome = 'reject'; MockBranch = 'Unknown'; MockType = 'Gdr'; MockTransition = $true; MockExpected = $false }
    ) {
        InModuleScope -Parameters @{
            mockBranch     = $MockBranch
            mockType       = $MockType
            mockTransition = $MockTransition
            mockExpected   = $MockExpected
        } -ScriptBlock {
            $mockBuild = @{
                Status          = 'Running'
                Version         = [System.Version] '16.0.1000.6'
                IsClustered     = $false
                ServicingBranch = $mockBranch
            }

            $mockPackage = @{
                Architecture    = 'amd64'
                BaselineVersion = [System.Version] '16.0.1000.6'
                Version         = [System.Version] '16.0.4140.3'
                UpdateType      = $mockType
            }

            Set-StrictMode -Version 1.0
            $mockResult = Test-SqlServerUpdateApplicability -EngineBuild $mockBuild -Package $mockPackage -AllowCumulativeUpdate:$mockTransition

            $mockResult | Should-Be $mockExpected
        }
    }
}
