[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Restore-SqlDscRSEncryptionKey' {
    Context 'When the key file on a network share cannot be resolved' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $mockPassword = ConvertTo-SecureString -String 'TestKey' -AsPlainText -Force
            $mockCredential = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)

            Mock -CommandName Split-Path -ParameterFilter { $Parent } -MockWith {
                return '\\server\keys'
            }

            Mock -CommandName Split-Path -ParameterFilter { $Leaf } -MockWith {
                return 'key.snk'
            }

            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
            Mock -CommandName Resolve-Path -MockWith {
                throw 'Missing key file'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should remove the temporary drive without restoring a key' {
            $restoreParameters = @{
                Configuration = $mockConfiguration
                Path          = '\\server\keys\key.snk'
                Password      = $mockPassword
                Credential    = $mockCredential
                DriveName     = 'TestKeyShare'
                Confirm       = $false
            }

            $null = { Restore-SqlDscRSEncryptionKey @restoreParameters } |
                Should-Throw -FullyQualifiedErrorId 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'

            Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'TestKeyShare' -and $Force
            }

            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByCredential'
                ExpectedParameters = '-Configuration <Object> -Path <string> -Password <securestring> [-Credential <pscredential>] [-DriveName <string>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have Configuration as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').Parameters['Configuration']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Path as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').Parameters['Path']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Password as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Restore-SqlDscRSEncryptionKey').Parameters['Password']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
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
        }

        It 'Should restore encryption key without errors' {
            $null = $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'RestoreEncryptionKey'
            } -Times 1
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

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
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

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Restore-SqlDscRSEncryptionKey -Password $mockPassword -Path $script:testKeyFilePath -Confirm:$false } | Should-Throw -FullyQualifiedErrorId 'RSRSEK0001,Restore-SqlDscRSEncryptionKey'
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

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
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

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
