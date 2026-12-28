[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Resolve-SqlServerUpdate' {
    Context 'When a baseline cannot be assessed' {
        It 'Should reject an unsupported <MockCondition> target' -ForEach @(
            @{ MockCondition = 'clustered'; MockVersion = '16.0.1000.6'; MockClustered = $true; MockBranch = 'Rtm' }
            @{ MockCondition = 'unclassified'; MockVersion = '16.0.1000.6'; MockClustered = $false; MockBranch = 'Unknown' }
            @{ MockCondition = 'pre-2017'; MockVersion = '13.0.1601.5'; MockClustered = $false; MockBranch = 'Rtm' }
        ) {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Version         = [System.Version] $MockVersion
                    Status          = 'Running'
                    ServicingBranch = $MockBranch
                    IsClustered     = $MockClustered
                }
            }

            InModuleScope -ScriptBlock {
                $mockPolicy = @{
                    InstanceName   = 'Sales'
                    MinimumVersion = [System.Version] '16.0.1000.6'
                }

                Set-StrictMode -Version 1.0
                $mockError = { Resolve-SqlServerUpdate -Policy $mockPolicy } | Should-Throw -AllowNonTerminatingError

                $mockError.FullyQualifiedErrorId | Should-MatchString '^RSSU0002,'
            }
        }
    }

    Context 'When the service is stopped' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith { [PSCustomObject] @{ Status = 'Stopped' } }
        }

        It 'Should report a missing prerequisite instead of an installable build' {
            InModuleScope -ScriptBlock {
                $mockPolicy = @{
                    InstanceName = 'Sales'
                    Path         = 'C:\Approved'
                }

                Set-StrictMode -Version 1.0
                $mockResult = Resolve-SqlServerUpdate -Policy $mockPolicy

                $mockResult.Compliant | Should-BeFalse
                $mockResult.Candidate | Should-BeNull
                $mockResult.Reason | Should-Be ($script:localizedData.Resolve_SqlServerUpdate_NotRunning -f 'Sales', 'Stopped')
            }
        }
    }
}
