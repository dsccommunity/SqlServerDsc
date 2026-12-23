[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscBackupFile' -Tag 'Public' {
    Context 'When creating a backup device fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

            Mock -CommandName New-Object -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Restore]::new()
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }

            Mock -CommandName New-Object -MockWith {
                throw 'Device creation failed'
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
            }
        }

        It 'Should report the failure and return false' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServer -BackupFile 'Sales.bak' -ErrorAction 'SilentlyContinue' -ErrorVariable mockErrors

            $result | Should-BeFalse
            $mockErrors[-1].Exception.Message | Should-Be 'Device creation failed'
        }
    }

    Context 'When verifying a valid backup file' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            $script:mockRestoreObject = $null

            Mock -CommandName New-Object -MockWith {
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore')
                {
                    $script:mockRestoreObject = [Microsoft.SqlServer.Management.Smo.Restore]::new()
                    $script:mockRestoreObject.MockSqlVerifyResult = $true

                    return $script:mockRestoreObject
                }

                # For BackupDeviceItem, use the real constructor
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem')
                {
                    return [Microsoft.SqlServer.Management.Smo.BackupDeviceItem]::new($ArgumentList[0], $ArgumentList[1])
                }
            }
        }

        It 'Should return true for a valid backup file' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\ValidBackup.bak'

            $result | Should-BeTrue
        }

        It 'Should return true when FileNumber is specified' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\ValidBackup.bak' -FileNumber 2

            $result | Should-BeTrue
        }
    }

    Context 'When verifying an invalid backup file' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            $script:mockRestoreObject = $null

            Mock -CommandName New-Object -MockWith {
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore')
                {
                    $script:mockRestoreObject = [Microsoft.SqlServer.Management.Smo.Restore]::new()
                    $script:mockRestoreObject.MockSqlVerifyResult = $false

                    return $script:mockRestoreObject
                }

                # For BackupDeviceItem, use the real constructor
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem')
                {
                    return [Microsoft.SqlServer.Management.Smo.BackupDeviceItem]::new($ArgumentList[0], $ArgumentList[1])
                }
            }
        }

        It 'Should return false for an invalid backup file' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\InvalidBackup.bak'

            $result | Should-BeFalse
        }

        It 'Should return false when FileNumber is specified' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\InvalidBackup.bak' -FileNumber 2

            $result | Should-BeFalse
        }
    }

    Context 'When SqlVerify throws an exception' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

            $script:mockRestoreObject = $null

            Mock -CommandName New-Object -MockWith {
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore')
                {
                    $script:mockRestoreObject = [Microsoft.SqlServer.Management.Smo.Restore]::new()
                    $script:mockRestoreObject.MockShouldThrowOnSqlVerify = $true

                    return $script:mockRestoreObject
                }

                # For BackupDeviceItem, use the real constructor
                if ($TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem')
                {
                    return [Microsoft.SqlServer.Management.Smo.BackupDeviceItem]::new($ArgumentList[0], $ArgumentList[1])
                }
            }
        }

        It 'Should report the verification failure and return false' {
            $result = Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\CorruptBackup.bak' -ErrorAction 'SilentlyContinue' -ErrorVariable verificationErrors

            $result | Should-BeFalse
            $verificationErrors[-1].FullyQualifiedErrorId | Should-Be 'TSBF0004,Test-SqlDscBackupFile'
            $verificationErrors[-1].TargetObject | Should-Be 'C:\Backups\CorruptBackup.bak'
        }

        It 'Should throw the verification error with ErrorAction Stop' {
            $null = { Test-SqlDscBackupFile -ServerObject $mockServerObject -BackupFile 'C:\Backups\CorruptBackup.bak' -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'TSBF0004,Test-SqlDscBackupFile'
        }
    }

    Context 'When pipeline is used' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
        }

        It 'Should accept ServerObject from pipeline' {
            $result = $mockServerObject | Test-SqlDscBackupFile -BackupFile 'C:\Backups\ValidBackup.bak'

            $result | Should-BeFalse
        }
    }

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [-BackupFile] <string> [[-FileNumber] <int>] [-LoadHistory] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscBackupFile').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )
            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have mandatory ServerObject parameter' {
            $result = (Get-Command -Name 'Test-SqlDscBackupFile').Parameters['ServerObject']
            $result.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have mandatory BackupFile parameter' {
            $result = (Get-Command -Name 'Test-SqlDscBackupFile').Parameters['BackupFile']
            $result.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have optional FileNumber parameter' {
            $result = (Get-Command -Name 'Test-SqlDscBackupFile').Parameters['FileNumber']
            $result.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should output Boolean type' {
            $result = Get-Command -Name 'Test-SqlDscBackupFile'
            $result.OutputType.Type | Should-ContainCollection ([System.Boolean])
        }
    }
}
