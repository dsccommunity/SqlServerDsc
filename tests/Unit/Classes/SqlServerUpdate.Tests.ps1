[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
        [PSCustomObject] @{
            Status          = 'Running'
            Version         = [System.Version] '16.0.4135.4'
            ServicingBranch = 'CumulativeUpdate'
            IsClustered     = $false
        }
    }

    $mockInitialize = {
        $script:mockResource = [SqlServerUpdate] @{
            InstanceName   = 'SQL'
            MinimumVersion = '16.0.4135.4'
        }
    }
}

Describe 'SqlServerUpdate\Get()' -Tag 'Get' {
    Context 'When the current state cannot be read' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith { throw 'Read failed' }
        }

        It 'Should propagate the failed read' {
            InModuleScope -ScriptBlock $mockInitialize
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Get() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
    It 'Should return the observed build and policy compliance' {
        InModuleScope -ScriptBlock $mockInitialize
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockState = $script:mockResource.Get()

            $mockState.InstalledVersion | Should-Be '16.0.4135.4'
            $mockState.ServicingBranch | Should-Be 'CumulativeUpdate'
            $mockState.Status | Should-Be 'Running'
            $mockState.Compliant | Should-BeTrue
        }
    }
}

Describe 'SqlServerUpdate\Test()' -Tag 'Test' {
    Context 'When the current state cannot be read' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith { throw 'Read failed' }
        }

        It 'Should propagate the failed read' {
            InModuleScope -ScriptBlock $mockInitialize
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Test() } | Should-Throw -AllowNonTerminatingError
            }
        }
    }
    Context 'When the prerequisite is <MockStatus>' -ForEach @(
        @{ MockStatus = 'Absent' }
        @{ MockStatus = 'Stopped' }
    ) {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Status          = $MockStatus
                    Version         = $null
                    ServicingBranch = 'Unknown'
                }
            }
        }

        It 'Should report drift without reading the repository' {
            InModuleScope -ScriptBlock $mockInitialize
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeFalse
            }
        }
    }

    It 'Should accept an observed build that meets the baseline' {
        InModuleScope -ScriptBlock $mockInitialize
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $script:mockResource.Test() | Should-BeTrue
        }
    }
}

Describe 'SqlServerUpdate\Set()' -Tag 'Set' {
    Context 'When Setup completes and a new reboot requirement appears' {
        BeforeAll {
            Mock -CommandName Update-SqlDscServerPatchLevel -MockWith {
                [PSCustomObject] @{
                    Status         = 'Installed'
                    RebootRequired = $true
                    ExitCode       = 0
                }
            }
        }

        It 'Should ask the LCM for a reboot after a successful update' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
            }

            Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Times 1 -Scope It
        }
    }
    BeforeAll {
        Mock -CommandName Set-DscMachineRebootRequired
        Mock -CommandName Test-SqlDscServerUpdate -MockWith { return $false }
        Mock -CommandName Update-SqlDscServerPatchLevel -MockWith {
            [PSCustomObject] @{
                Status         = 'RebootRequired'
                RebootRequired = $true
                ExitCode       = 3010
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock $mockInitialize
        InModuleScope -ScriptBlock {
            $script:mockResource.Path = 'C:\Approved'
            $script:mockResource.AcceptLicensingTerms = $true
        }
    }

    It 'Should ask the LCM for a reboot after exit code 3010' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $script:mockResource.Set()
        }

        Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Times 1 -Scope It
    }

    It 'Should leave reboot control to the caller if suppressed' {
        InModuleScope -ScriptBlock {
            $script:mockResource.SuppressReboot = $true
            Set-StrictMode -Version 1.0
            $script:mockResource.Set()
        }

        Should-Invoke -CommandName Update-SqlDscServerPatchLevel -Exactly -Times 1 -Scope It -ParameterFilter {
            $AcceptLicensingTerms -and $InstanceName -eq 'SQL' -and $Force
        }
        Should-NotInvoke -CommandName Set-DscMachineRebootRequired
    }

    Context 'When another operation has already requested a reboot' {
        BeforeAll {
            Mock -CommandName Update-SqlDscServerPatchLevel -MockWith {
                [PSCustomObject] @{
                    Status         = 'SkippedPendingReboot'
                    RebootRequired = $true
                    ExitCode       = $null
                }
            }
        }

        It 'Should block dependent resources without requesting a reboot' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
            }

            Should-NotInvoke -CommandName Set-DscMachineRebootRequired
        }
    }

    Context 'When the build cannot be read' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith { throw 'Read error' }
        }

        It 'Should stop before installation' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
            }

            Should-NotInvoke -CommandName Update-SqlDscServerPatchLevel
        }
    }

    Context 'When a service starts between checks' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Status          = $mockStatus
                    Version         = $null
                    ServicingBranch = 'Unknown'
                }
            }

            Mock -CommandName Test-SqlDscServerUpdate -MockWith { return $mockCompliant }
            Mock -CommandName Update-SqlDscServerPatchLevel -MockWith {
                [PSCustomObject] @{
                    Status   = 'Installed'
                    ExitCode = 0
                }
            }
        }

        It 'Should recheck the prerequisite and apply only one update' {
            $mockStatus = 'Stopped'
            $mockCompliant = $false
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
            }

            $mockStatus = 'Running'
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
            }

            $mockCompliant = $true
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
            }

            Should-Invoke -CommandName Update-SqlDscServerPatchLevel -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Set-DscMachineRebootRequired
        }
    }
}

Describe 'SqlServerUpdate\Export()' -Tag 'Export' {
    BeforeAll {
        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            [PSCustomObject] @{ InstanceName = 'SQL' }
            [PSCustomObject] @{ InstanceName = 'Sales' }
        }

        Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
            [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        }
    }

    It 'Should export the observed builds as minimums without consent or secrets' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockResult = [SqlServerUpdate]::Export()

            $mockResult.Count | Should-Be 2
            foreach ($mockEntry in $mockResult)
            {
                $mockEntry.MinimumVersion | Should-Be '16.0.4135.4'
                $mockEntry.ServicingPolicy | Should-Be 'CumulativeUpdate'
                $mockEntry.MaximumVersion | Should-BeNull
                $mockEntry.Path | Should-BeNull
                $mockEntry.SourceCredential | Should-BeNull
                $mockEntry.AcceptLicensingTerms | Should-BeNull
            }
        }
    }

    It 'Should restrict the export to a registered instance' {
        InModuleScope -ScriptBlock {
            $mockFilter = [SqlServerUpdate] @{ InstanceName = 'Sales' }
            Set-StrictMode -Version 1.0
            $mockResult = [SqlServerUpdate]::Export($mockFilter)

            $mockResult.Count | Should-Be 1
            $mockResult[0].InstanceName | Should-Be 'Sales'
        }
    }

    It 'Should return an empty array for an absent instance' {
        InModuleScope -ScriptBlock {
            $mockFilter = [SqlServerUpdate] @{ InstanceName = 'Unknown' }
            Set-StrictMode -Version 1.0
            $mockResult = [SqlServerUpdate]::Export($mockFilter)

            $mockResult.Count | Should-Be 0
        }

        Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
    }
}
