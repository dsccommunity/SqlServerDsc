[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    $mockUnavailableStatuses = @(
        @{ MockStatus = 'Absent' }
        @{ MockStatus = 'Stopped' }
    )
}

BeforeAll {
    $mockObservedBuild = [PSCustomObject] @{
        Status          = 'Running'
        Version         = [System.Version] '16.0.4135.4'
        ServicingBranch = 'CumulativeUpdate'
        IsClustered     = $false
    }

    Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
        return $mockObservedBuild
    }

    Mock -CommandName Find-SqlDscServerUpdatePackage

    $mockInitialize = {
        $script:mockResource = [SqlServerUpdate] @{
            InstanceName   = 'SQL'
            MinimumVersion = '16.0.4135.4'
        }
    }
}

Describe 'SqlServerUpdate' {
    It 'Should expose Reasons without a Compliant property' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0
            $mockResource = [SqlServerUpdate]::new()

            $mockResource.PSObject.Properties.Name | Should-ContainCollection 'Reasons'
            $mockResource.PSObject.Properties.Name | Should-NotContainCollection 'Compliant'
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

    Context 'When the installed build satisfies the specified minimum' {
        It 'Should return the observed build with no reasons for drift' {
            InModuleScope -ScriptBlock $mockInitialize
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockState = $script:mockResource.Get()

                $mockState.InstalledVersion | Should-Be '16.0.4135.4'
                $mockState.ServicingBranch | Should-Be 'CumulativeUpdate'
                $mockState.Status | Should-Be 'Running'
                $mockState.Reasons | Should-BeCollection -Count 0
            }

            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'SQL'
            }
            Should-NotInvoke -CommandName Get-SqlDscDatabaseEngineBuild -ParameterFilter {
                $InstanceName -ne 'SQL'
            }
        }
    }

    Context 'When no policy is supplied' {
        It 'Should return the observed build and explain the missing policy' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{ InstanceName = 'SQL' }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.InstalledVersion | Should-Be '16.0.4135.4'
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:Path'
            }

            Should-NotInvoke -CommandName Find-SqlDscServerUpdatePackage
        }
    }

    Context 'When the instance is <MockStatus>' -ForEach $mockUnavailableStatuses {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Status          = $MockStatus
                    Version         = $null
                    ServicingBranch = 'Unknown'
                }
            }
        }

        It 'Should explain why the instance must be started before an update' {
            InModuleScope -Parameters @{ MockStatus = $MockStatus } -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName = 'SQL'
                    Path         = 'C:\Approved'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.Status | Should-Be $MockStatus
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:Status'
                $mockState.Reasons[0].Phrase |
                    Should-Be ($script:localizedData.Resolve_SqlServerUpdate_NotRunning -f 'SQL', $MockStatus)
            }

            Should-NotInvoke -CommandName Find-SqlDscServerUpdatePackage
        }
    }

    Context 'When the installed build is below the minimum without an available update' {
        It 'Should report the required minimum and installed build' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName   = 'SQL'
                    MinimumVersion = '16.0.4140.3'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:MinimumVersion'
                $mockState.Reasons[0].Phrase | Should-MatchString '16\.0\.4135\.4'
                $mockState.Reasons[0].Phrase | Should-MatchString '16\.0\.4140\.3'
            }
        }
    }

    Context 'When a newer approved package is available' {
        BeforeAll {
            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    FilePath        = 'C:\Approved\SQLServer2022-KB5042578-x64.exe'
                    Version         = [System.Version] '16.0.4140.3'
                    BaselineVersion = [System.Version] '16.0.4135.4'
                    Architecture    = 'amd64'
                    UpdateType      = 'CumulativeUpdateGdr'
                }
            }
        }

        It 'Should report the installed build and newer approved build' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName = 'SQL'
                    Path         = 'C:\Approved'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:InstalledVersion'
                $mockState.Reasons[0].Phrase | Should-MatchString '16\.0\.4135\.4'
                $mockState.Reasons[0].Phrase | Should-MatchString '16\.0\.4140\.3'
            }
        }
    }

    Context 'When the specified package is missing' {
        BeforeAll {
            Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
                throw [System.Management.Automation.ErrorRecord]::new(
                    [System.Management.Automation.ItemNotFoundException]::new('File not found.'),
                    'PathNotFound',
                    [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                    $FilePath
                )
            }
        }

        It 'Should identify the missing package' {
            InModuleScope -Parameters @{ MockPath = $TestDrive } -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName = 'SQL'
                    Path         = $MockPath
                    Package      = 'SQLServer2022-KB5042578-x64.exe'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockMissingPath = Join-Path -Path $MockPath -ChildPath $mockResource.Package
                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:Package'
                $mockState.Reasons[0].Phrase |
                    Should-Be ($script:localizedData.Resolve_SqlServerUpdate_MissingPackage -f $mockMissingPath)
            }
        }
    }

    Context 'When switching to the CU branch requires a package' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Status          = 'Running'
                    Version         = [System.Version] '16.0.1125.1'
                    ServicingBranch = 'Gdr'
                    IsClustered     = $false
                }
            }
        }

        It 'Should report that the servicing branch policy is unmet' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName    = 'SQL'
                    Path            = 'C:\Approved'
                    ServicingPolicy = 'CumulativeUpdate'
                }

                Set-StrictMode -Version 1.0
                $mockState = $mockResource.Get()

                $mockState.Reasons | Should-BeCollection -Count 1
                $mockState.Reasons[0].Code | Should-Be 'SqlServerUpdate:SqlServerUpdate:ServicingPolicy'
                $mockState.Reasons[0].Phrase | Should-BeTruthy
            }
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

    Context 'When the prerequisite is <MockStatus>' -ForEach $mockUnavailableStatuses {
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
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName = 'SQL'
                    Path         = 'C:\Approved'
                }

                Set-StrictMode -Version 1.0
                $mockResource.Test() | Should-BeFalse
            }

            Should-NotInvoke -CommandName Find-SqlDscServerUpdatePackage
        }
    }

    Context 'When the installed build satisfies the specified minimum' {
        It 'Should accept an observed build that meets the baseline' {
            InModuleScope -ScriptBlock $mockInitialize
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Test() | Should-BeTrue
            }

            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'SQL'
            }
            Should-NotInvoke -CommandName Get-SqlDscDatabaseEngineBuild -ParameterFilter {
                $InstanceName -ne 'SQL'
            }
        }
    }

    Context 'When the installed build is below the minimum' {
        It 'Should report drift' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlServerUpdate] @{
                    InstanceName   = 'SQL'
                    MinimumVersion = '16.0.4140.3'
                }

                Set-StrictMode -Version 1.0
                $mockResource.Test() | Should-BeFalse
            }
        }
    }
}

Describe 'SqlServerUpdate\Set()' -Tag 'Set' {
    BeforeAll {
        Mock -CommandName Set-DscMachineRebootRequired
        Mock -CommandName Resolve-SqlServerUpdate -MockWith {
            @{
                Build      = $mockObservedBuild
                Compliant  = $false
                Candidate  = [PSCustomObject] @{ Version = [System.Version] '16.0.4140.3' }
                Reason     = $null
                ReasonCode = 'InstalledVersion'
            }
        }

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
            Mock -CommandName Resolve-SqlServerUpdate -MockWith { throw 'Read error' }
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
            Mock -CommandName Resolve-SqlServerUpdate -MockWith {
                return $mockPolicyResult
            }

            Mock -CommandName Update-SqlDscServerPatchLevel -MockWith {
                [PSCustomObject] @{
                    Status         = 'Installed'
                    RebootRequired = $false
                    ExitCode       = 0
                }
            }
        }

        It 'Should recheck the prerequisite and apply only one update' {
            $mockPolicyResult = @{
                Build      = [PSCustomObject] @{
                    Status          = 'Stopped'
                    Version         = $null
                    ServicingBranch = 'Unknown'
                }
                Compliant  = $false
                Candidate  = $null
                Reason     = 'Start the Database Engine.'
                ReasonCode = 'Status'
            }

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockResource.Set() } | Should-Throw -AllowNonTerminatingError
            }

            $mockPolicyResult.Build = $mockObservedBuild
            $mockPolicyResult.Candidate = [PSCustomObject] @{ Version = [System.Version] '16.0.4140.3' }
            $mockPolicyResult.Reason = $null
            $mockPolicyResult.ReasonCode = 'InstalledVersion'

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockResource.Set()
            }

            $mockPolicyResult.Build = [PSCustomObject] @{
                Status          = 'Running'
                Version         = $mockPolicyResult.Candidate.Version
                ServicingBranch = 'CumulativeUpdate'
            }
            $mockPolicyResult.Compliant = $true
            $mockPolicyResult.ReasonCode = $null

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

    Context 'When local instance discovery fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw 'Instance discovery failed.'
            }
        }

        It 'Should report the discovery error for the requested instance' {
            InModuleScope -ScriptBlock {
                $mockFilter = [SqlServerUpdate] @{ InstanceName = 'Sales' }
                $mockMessage = $mockFilter.localizedData.DiscoveryFailed -f $mockFilter.InstanceName

                Set-StrictMode -Version 1.0
                $null = { [SqlServerUpdate]::Export($mockFilter) } |
                    Should-Throw -ExceptionMessage "*$mockMessage*" -AllowNonTerminatingError
            }

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }
}
