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

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscBackupFileList').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscBackupFileList'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-BackupFile] <string> [[-FileNumber] <int>] [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscBackupFileList'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('ServerObject')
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

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Get-SqlDscBackupFileList'
                MockParameterName = 'FileNumber'
                MockMinimum       = 1
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscBackupFileList').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('BackupFileSpec[]') -IgnoreOrder
        }
    }
}
