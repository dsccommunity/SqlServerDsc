[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscBackupFileList' -Tag 'Public' {
    Context 'When ReadFileList fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName New-Object -MockWith {
                & (Get-Command -Name New-Object -CommandType Cmdlet) @PesterBoundParameters
            }
            Mock -CommandName New-Object -MockWith {
                $mockOperation = [Microsoft.SqlServer.Management.Smo.Restore]::new()
                $mockOperation.MockShouldThrowOnReadFileList = $true
                return $mockOperation
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
        }

        It 'Should report the failed file list lookup' {
            $null = { Get-SqlDscBackupFileList -ServerObject $mockServer -BackupFile 'Sales.bak' } |
                Should-Throw -FullyQualifiedErrorId 'GSBFL0002,Get-SqlDscBackupFileList'
        }
    }

    Context 'When reading file list from a backup file' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
        }

        It 'Should return empty array when backup has no files (mock returns null DataTable)' {
            # The stub's ReadFileList returns MockReadFileListResult which defaults to null
            $result = Get-SqlDscBackupFileList -ServerObject $mockServerObject -BackupFile 'C:\Backups\TestBackup.bak'

            $result | Should-BeFalsy
        }

        It 'Should accept FileNumber parameter' {
            $result = Get-SqlDscBackupFileList -ServerObject $mockServerObject -BackupFile 'C:\Backups\TestBackup.bak' -FileNumber 2

            $result | Should-BeFalsy
        }
    }

    Context 'When pipeline is used' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
        }

        It 'Should accept ServerObject from pipeline' {
            $result = $mockServerObject | Get-SqlDscBackupFileList -BackupFile 'C:\Backups\TestBackup.bak'

            $result | Should-BeFalsy
        }
    }

    Context 'Parameter validation' {
        It 'Should have mandatory ServerObject parameter' {
            $result = (Get-Command -Name 'Get-SqlDscBackupFileList').Parameters['ServerObject']
            $result.Attributes.Mandatory | Should-ContainCollection $true
        }

        It 'Should have mandatory BackupFile parameter' {
            $result = (Get-Command -Name 'Get-SqlDscBackupFileList').Parameters['BackupFile']
            $result.Attributes.Mandatory | Should-ContainCollection $true
        }

        It 'Should have optional FileNumber parameter' {
            $result = (Get-Command -Name 'Get-SqlDscBackupFileList').Parameters['FileNumber']
            $result.Attributes.Mandatory | Should-NotContainCollection $true
        }

        It 'Should have FileNumber parameter with range validation' {
            $result = (Get-Command -Name 'Get-SqlDscBackupFileList').Parameters['FileNumber']
            $rangeAttribute = $result.Attributes | Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }
            $rangeAttribute.MinRange | Should-Be 1
            $rangeAttribute.MaxRange | Should-Be 2147483647
        }
    }
}
