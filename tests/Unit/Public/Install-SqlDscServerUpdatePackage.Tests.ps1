[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Script Analyzer does not recognize Pester test variables.')]
param ()

Describe 'Install-SqlDscServerUpdatePackage' {
    It 'Should expose one parameter set with the supported installer parameters' {
        $mockCommand = Get-Command -Name 'Install-SqlDscServerUpdatePackage'

        $mockCommand.ParameterSets.Count | Should-Be 1
        $mockCommand.ParameterSets[0].Name | Should-Be '__AllParameterSets'
        $mockCommand.ParameterSets[0].ToString() | Should-Be (
            '[-FilePath] <string> [[-InstanceName] <string>] [[-SourceCredential] <pscredential>] ' +
            '[[-ExpectedVersion] <version>] [[-BuildReferencePath] <string>] -AcceptLicensingTerms [-AllowCumulativeUpdate] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        )
    }

    Context 'When the caller does not accept the license terms' {
        BeforeAll {
            Mock -CommandName Start-SqlSetupProcess
        }

        It 'Should fail without starting Setup' {
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath 'Approved.exe' -InstanceName 'Sales' -Force -AcceptLicensingTerms:$false
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0001,Install-SqlDscServerUpdatePackage'

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }
    }

    Context 'When the package and target state are known' {
        BeforeAll {
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'SQLServer2022-KB5022375-x64.exe'
            Set-Content -LiteralPath $mockPackagePath -Value 'Package fixture.'

            Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    FilePath        = $FilePath
                    Version         = [System.Version] '16.0.4003.1'
                    BaselineVersion = [System.Version] '16.0.1000.6'
                    KB              = 'KB5022375'
                    UpdateType      = $script:mockUpdateType
                    Architecture    = 'amd64'
                }
            }

            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                $mockVersion = if ($script:mockAfterInstall) { [System.Version] '16.0.4003.1' } else { [System.Version] '16.0.1000.6' }
                $mockBranch = if ($script:mockAfterInstall) { 'CumulativeUpdate' } else { 'Rtm' }

                [PSCustomObject] @{
                    InstanceName    = 'Sales'
                    InstanceId      = 'MSSQL16.Sales'
                    Status          = 'Running'
                    Version         = $mockVersion
                    IsClustered     = $false
                    ServicingBranch = $mockBranch
                }
            }

            Mock -CommandName Start-SqlSetupProcess -MockWith {
                $script:mockAfterInstall = $script:mockInstallerExitCode -eq 0 -and $script:mockUpdateRunningBuild
                $script:mockStagedPath = $FilePath
                $script:mockArgumentsUsed = $ArgumentList
                return $script:mockInstallerExitCode
            }

            Mock -CommandName Test-PendingRestart -MockWith { return $script:mockPendingRestart }
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $script:mockPackageAuthentic }
            Mock -CommandName Assert-SqlServerUpdateRestartDetection
        }

        BeforeEach {
            $script:mockAfterInstall = $false
            $script:mockPendingRestart = $false
            $script:mockPackageAuthentic = $true
            $script:mockUpdateType = 'CumulativeUpdate'
            $script:mockUpdateRunningBuild = $true
            $script:mockInstallerExitCode = 0
            $script:mockStagedPath = $null
            $script:mockArgumentsUsed = $null
        }

        It 'Should leave the instance unchanged under WhatIf and Force' {
            $null = Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force -WhatIf -ErrorAction 'Stop'

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should reject a branch change without consent' {
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0003,Install-SqlDscServerUpdatePackage'

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should reject a CU-branch security package before a CU is installed' {
            $script:mockUpdateType = 'CumulativeUpdateGdr'
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0003,Install-SqlDscServerUpdatePackage'

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should reject a build different from the selected build' {
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4' -AllowCumulativeUpdate -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0004,Install-SqlDscServerUpdatePackage'

            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should skip installation while Windows needs a reboot' {
            $script:mockPendingRestart = $true
            $mockResult = Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force -ErrorAction 'Stop'

            $mockResult.Status | Should-Be 'SkippedPendingReboot'
            $mockResult.RebootRequired | Should-BeTrue
            $mockResult.ExitCode | Should-BeNull
            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should leave the source file available if the staged signature cannot be verified' {
            $script:mockPackageAuthentic = $false
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0010,Install-SqlDscServerUpdatePackage'

            Test-Path -LiteralPath $mockPackagePath | Should-BeTrue
            Should-NotInvoke -CommandName Start-SqlSetupProcess
        }

        It 'Should patch one instance, verify the running build, and remove the staged copy' {
            $mockResult = Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force -ErrorAction 'Stop'

            $mockResult.Status | Should-Be 'Installed'
            $mockResult.InstanceName | Should-Be 'Sales'
            $mockResult.PreviousVersion | Should-Be ([System.Version] '16.0.1000.6')
            $mockResult.TargetVersion | Should-Be ([System.Version] '16.0.4003.1')
            $mockResult.InstalledVersion | Should-Be ([System.Version] '16.0.4003.1')
            $mockResult.ExitCode | Should-Be 0
            $mockResult.RebootRequired | Should-BeFalse
            $script:mockArgumentsUsed | Should-MatchString '/Action=Patch /InstanceName="Sales"'
            $script:mockArgumentsUsed | Should-NotMatchString '/AllInstances'
            $script:mockStagedPath | Should-NotBe $mockPackagePath
            Test-Path -LiteralPath $script:mockStagedPath | Should-BeFalse
            Test-Path -LiteralPath $mockPackagePath | Should-BeTrue
            Should-Invoke -CommandName Start-SqlSetupProcess -Exactly -Times 1 -Scope It
        }

        It 'Should report restart outcome <MockStatus> from exit code <MockExitCode>' -ForEach @(
            @{ MockExitCode = 3010; MockStatus = 'RebootRequired' }
            @{ MockExitCode = 1641; MockStatus = 'RebootInitiated' }
        ) {
            $script:mockInstallerExitCode = $MockExitCode
            $mockResult = Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force -ErrorAction 'Stop'

            $mockResult.Status | Should-Be $MockStatus
            $mockResult.ExitCode | Should-Be $MockExitCode
            $mockResult.RebootRequired | Should-BeTrue
            $mockResult.InstalledVersion | Should-BeNull
            Test-Path -LiteralPath $script:mockStagedPath | Should-BeFalse
        }

        It 'Should fail if Setup exits successfully and the running build remains unchanged' {
            $script:mockUpdateRunningBuild = $false
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0009,Install-SqlDscServerUpdatePackage'

            Test-Path -LiteralPath $script:mockStagedPath | Should-BeFalse
        }

        It 'Should report a Setup failure and remove the staged copy' {
            $script:mockInstallerExitCode = 1603
            $null = {
                Install-SqlDscServerUpdatePackage -FilePath $mockPackagePath -InstanceName 'Sales' -AllowCumulativeUpdate -AcceptLicensingTerms -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISDSUP0008,Install-SqlDscServerUpdatePackage'

            Test-Path -LiteralPath $script:mockStagedPath | Should-BeFalse
        }
    }
}
