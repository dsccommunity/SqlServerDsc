[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Backup-SqlDscRSEncryptionKey' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ByCredential'
                ExpectedParameters = '-Configuration <Object> -Path <string> -Password <securestring> [-Credential <pscredential>] [-DriveName <string>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have Configuration as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').Parameters['Configuration']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Path as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').Parameters['Path']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Password as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').Parameters['Password']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }
    }

    Context 'When backing up encryption key successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    KeyFile = [System.Text.Encoding]::UTF8.GetBytes('MockKeyFileContent')
                }
            }
        }

        It 'Should backup encryption key without errors' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $null = $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'BackupEncryptionKey'
            } -Times 1 -Scope It

            Test-Path -Path $testPath | Should-BeTrue
        }

        It 'Should not return anything by default' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey2.snk'

            $result = $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When backing up encryption key with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    KeyFile = [System.Text.Encoding]::UTF8.GetBytes('MockKeyFileContent')
                }
            }
        }

        It 'Should return the configuration CIM instance' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $result = $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When backing up encryption key with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    KeyFile = [System.Text.Encoding]::UTF8.GetBytes('MockKeyFileContent')
                }
            }
        }

        It 'Should backup encryption key without confirmation' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $null = $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method BackupEncryptionKey() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'FailedExport.snk'

            $null = { $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -Confirm:$false } |
                Should-Throw -FullyQualifiedErrorId 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'

            Test-Path -LiteralPath $testPath | Should-BeFalse
        }
    }

    Context 'When a network share requires credentials' {
        BeforeAll {
            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force
            $mockParameters = @{
                Configuration = [PSCustomObject] @{ InstanceName = 'SSRS' }
                Password      = $mockPassword
                Credential    = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)
                DriveName     = 'TestKeyBackup'
                Confirm       = $false
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{ KeyFile = [System.Byte[]] @(1, 2, 3) }
            }

            # Simulate the share while keeping all file writes inside TestDrive.
            Mock -CommandName Split-Path -ParameterFilter { $Parent } -MockWith {
                return '\\Server\Share'
            }

            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
        }

        It 'Should write the key to a new file and remove the temporary drive' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'NewKey.snk'

            $null = Backup-SqlDscRSEncryptionKey @mockParameters -Path $testPath

            [System.IO.File]::ReadAllBytes($testPath) | Should-BeCollection -Count 3

            Should-Invoke -CommandName New-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq $mockParameters.DriveName -and $Root -eq '\\Server\Share' -and
                $Credential -eq $mockParameters.Credential
            }
            Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq $mockParameters.DriveName
            }
        }

        Context 'When the file write fails' {
            It 'Should report the failure and remove the temporary drive' {
                $testPath = Join-Path -Path $TestDrive -ChildPath 'MissingFolder/Key.snk'

                $null = { Backup-SqlDscRSEncryptionKey @mockParameters -Path $testPath -PassThru } |
                    Should-Throw -FullyQualifiedErrorId 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'

                Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Name -eq $mockParameters.DriveName
                }
            }
        }

        Context 'When the temporary drive cannot be removed' {
            BeforeAll {
                Mock -CommandName Remove-PSDrive -MockWith {
                    throw 'Drive removal failed'
                }
            }

            It 'Should report the cleanup failure after writing the key' {
                $testPath = Join-Path -Path $TestDrive -ChildPath 'FailedCleanup.snk'

                $backupError = { Backup-SqlDscRSEncryptionKey @mockParameters -Path $testPath -PassThru } |
                    Should-Throw -FullyQualifiedErrorId 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'

                $backupError.Exception.InnerException.Message | Should-Be 'Drive removal failed'
                Test-Path -LiteralPath $testPath | Should-BeTrue
            }
        }

        Context 'When the drive cannot be created' {
            BeforeAll {
                Mock -CommandName New-PSDrive -MockWith {
                    throw 'Drive already exists'
                }
            }

            It 'Should leave the file and existing drive untouched' {
                $testPath = Join-Path -Path $TestDrive -ChildPath 'FailedDrive.snk'

                $null = { Backup-SqlDscRSEncryptionKey @mockParameters -Path $testPath } |
                    Should-Throw -FullyQualifiedErrorId 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'

                Test-Path -LiteralPath $testPath | Should-BeFalse
                Should-NotInvoke -CommandName Remove-PSDrive
            }
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $null = $mockCimInstance | Backup-SqlDscRSEncryptionKey -Password $mockPassword -Path $testPath -WhatIf

            Should-NotInvoke -CommandName Invoke-RsCimMethod

            Test-Path -Path $testPath | Should-BeFalse
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    KeyFile = [System.Text.Encoding]::UTF8.GetBytes('MockKeyFileContent')
                }
            }
        }

        It 'Should backup encryption key' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $null = Backup-SqlDscRSEncryptionKey -Configuration $mockCimInstance -Password $mockPassword -Path $testPath -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
        }
    }
}
