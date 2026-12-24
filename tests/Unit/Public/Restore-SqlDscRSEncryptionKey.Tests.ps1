[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Restore-SqlDscRSEncryptionKey' {
    Context 'When a network share requires credentials' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $mockPassword = ConvertTo-SecureString -String 'TestKey' -AsPlainText -Force
            $restoreParameters = @{
                Path       = '\\server\keys\key.snk'
                Password   = $mockPassword
                Credential = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)
                DriveName  = 'TestKeyShare'
                Confirm    = $false
                PassThru   = $true
            }

            $testKeyPath = Join-Path -Path $TestDrive -ChildPath 'ShareKey.snk'
            [System.IO.File]::WriteAllBytes($testKeyPath, [System.Byte[]] @(1, 2, 3))

            Mock -CommandName Split-Path -ParameterFilter { $Parent } -MockWith {
                return '\\server\keys'
            }

            Mock -CommandName Split-Path -ParameterFilter { $Leaf } -MockWith {
                return 'key.snk'
            }

            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
            Mock -CommandName Resolve-Path -MockWith {
                return @{ ProviderPath = $testKeyPath }
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should restore the key and remove the temporary drive' {
            $result = Restore-SqlDscRSEncryptionKey @restoreParameters -Configuration $mockConfiguration

            $result | Should-Be $mockConfiguration
            Should-Invoke -CommandName New-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq $restoreParameters.DriveName -and $Root -eq '\\server\keys' -and
                $Credential -eq $restoreParameters.Credential
            }
            Should-Invoke -CommandName Resolve-Path -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq 'TestKeyShare:\key.snk'
            }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'RestoreEncryptionKey' -and $Arguments.Length -eq 3
            }
            Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq $restoreParameters.DriveName -and $Force
            }
        }

        BeforeDiscovery {
            $shareFailures = @(
                @{
                    Stage                = 'path resolution'
                    ResolutionFails      = $true
                    ExpectedPrimaryError = 'Path resolution failed'
                }
                @{
                    Stage                = 'file read'
                    ReadFails            = $true
                    ExpectedPrimaryError = '*MissingShareKey.snk*'
                }
                @{
                    Stage                = 'drive removal'
                    CleanupFails         = $true
                    ExpectedPrimaryError = 'Drive removal failed'
                }
                @{
                    Stage                = 'path resolution and drive removal'
                    ResolutionFails      = $true
                    CleanupFails         = $true
                    ExpectedPrimaryError = 'Path resolution failed'
                    ExpectedCleanupError = '*Drive removal failed*'
                }
                @{
                    Stage                = 'drive acquisition'
                    AcquisitionFails     = $true
                    ExpectedPrimaryError = 'Drive already exists'
                }
            )
        }

        Context 'When the <Stage> fails' -ForEach $shareFailures {
            BeforeAll {
                if ($AcquisitionFails)
                {
                    Mock -CommandName New-PSDrive -MockWith {
                        throw 'Drive already exists'
                    }
                }

                if ($ResolutionFails)
                {
                    Mock -CommandName Resolve-Path -MockWith {
                        throw 'Path resolution failed'
                    }
                }

                if ($ReadFails)
                {
                    $missingKeyPath = Join-Path -Path $TestDrive -ChildPath 'MissingShareKey.snk'

                    Mock -CommandName Resolve-Path -MockWith {
                        return @{ ProviderPath = $missingKeyPath }
                    }
                }

                if ($CleanupFails)
                {
                    Mock -CommandName Remove-PSDrive -MockWith {
                        throw 'Drive removal failed'
                    }
                }
            }

            It 'Should end the pipeline for the shared path' {
                $configurations = @(
                    $mockConfiguration
                    [PSCustomObject] @{ InstanceName = 'SecondInstance' }
                )

                $failure = { $configurations | Restore-SqlDscRSEncryptionKey @restoreParameters } | Should-Throw

                $failure.FullyQualifiedErrorId | Should-Be 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
                $failure.Exception.InnerException.Message | Should-BeLikeString $ExpectedPrimaryError
                Should-Invoke -CommandName New-PSDrive -Exactly -Times 1 -Scope It

                if ($ExpectedCleanupError)
                {
                    $failure.Exception.Message | Should-BeLikeString $ExpectedCleanupError
                }

                Should-NotInvoke -CommandName Invoke-RsCimMethod
                if ($AcquisitionFails)
                {
                    Should-NotInvoke -CommandName Resolve-Path
                    Should-NotInvoke -CommandName Remove-PSDrive
                }
                else
                {
                    Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It
                }
            }

            It 'Should let a guarded caller catch the failure without restoring the key' {
                $restoreError = $null
                $output = [System.Collections.Generic.List[System.Object]]::new()

                try
                {
                    Restore-SqlDscRSEncryptionKey @restoreParameters -Configuration $mockConfiguration -ErrorAction 'Stop' |
                        ForEach-Object -Process { $output.Add($_) }
                }
                catch
                {
                    $restoreError = $_
                }

                $output.Count | Should-Be 0
                $restoreError.FullyQualifiedErrorId | Should-Be 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
                $restoreError.Exception.InnerException.Message | Should-BeLikeString $ExpectedPrimaryError

                if ($ExpectedCleanupError)
                {
                    $restoreError.Exception.Message | Should-BeLikeString $ExpectedCleanupError
                }

                Should-NotInvoke -CommandName Invoke-RsCimMethod
                if ($AcquisitionFails)
                {
                    Should-NotInvoke -CommandName Resolve-Path
                    Should-NotInvoke -CommandName Remove-PSDrive
                }
                else
                {
                    Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It
                }
            }
        }

        Context 'When the provider fails for one configuration' {
            BeforeAll {
                $configurations = @(
                    $mockConfiguration
                    [PSCustomObject] @{ InstanceName = 'SecondInstance' }
                )

                Mock -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance -eq $mockConfiguration } -MockWith {
                    throw 'Provider failed'
                }
            }

            It 'Should report the first failure and return only the second configuration' {
                $records = @($configurations | Restore-SqlDscRSEncryptionKey @restoreParameters -ErrorAction 'Continue' 2>&1)
                $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

                $result.Count | Should-Be 1
                $result[0] | Should-Be $configurations[1]
                $commandErrors.Count | Should-Be 1
                $commandErrors[0].FullyQualifiedErrorId | Should-Be 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
                $commandErrors[0].Exception.InnerException.Message | Should-Be 'Provider failed'

                Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 2 -Scope It
                Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 2 -Scope It
            }

            It 'Should stop before the second configuration with ErrorAction Stop' {
                $restoreError = $null
                $output = [System.Collections.Generic.List[System.Object]]::new()

                try
                {
                    $configurations | Restore-SqlDscRSEncryptionKey @restoreParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $output.Add($_) }
                }
                catch
                {
                    $restoreError = $_
                }

                $output.Count | Should-Be 0
                $restoreError.FullyQualifiedErrorId | Should-Be 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
                $restoreError.Exception.InnerException.Message | Should-Be 'Provider failed'

                Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Restore-SqlDscRSEncryptionKey'
                MockParameterSetName   = 'ByCredential'
                MockExpectedParameters = '-Configuration <Object> -Path <string> -Password <securestring> [-Credential <pscredential>] [-DriveName <string>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Restore-SqlDscRSEncryptionKey'
                MockParameterSetName           = 'ByCredential'
                MockExpectedPipelineParameters = @('Configuration')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Restore-SqlDscRSEncryptionKey').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When restoring encryption key successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
            Mock -CommandName Resolve-Path
        }

        It 'Should restore a local key without creating a drive' {
            $restoreParameters = @{
                Password   = $mockPassword
                Path       = $script:testKeyFilePath
                Credential = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)
                Confirm    = $false
            }

            $null = $mockCimInstance | Restore-SqlDscRSEncryptionKey @restoreParameters

            Should-NotInvoke -CommandName New-PSDrive
            Should-NotInvoke -CommandName Resolve-Path
            Should-NotInvoke -CommandName Remove-PSDrive
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'RestoreEncryptionKey'
            }
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When restoring encryption key with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When restoring encryption key with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should restore encryption key without confirmation' {
            $null = $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method RestoreEncryptionKey() failed with an error.'
            }
        }

        It 'Should throw a terminating error with ErrorAction Stop' {
            $null = { $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -Confirm:$false -ErrorAction 'Stop' } | Should-Throw -FullyQualifiedErrorId 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $null = $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -WhatIf

            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            # Create a test key file using TestDrive
            $script:testKeyFilePath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'
            [System.IO.File]::WriteAllBytes($script:testKeyFilePath, [byte[]] @(1, 2, 3, 4))

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should restore encryption key' {
            $null = Restore-SqlDscRSEncryptionKey -Configuration $mockCimInstance -Password $mockPassword -Path $script:testKeyFilePath -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
        }
    }
}
