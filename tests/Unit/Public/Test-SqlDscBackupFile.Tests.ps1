[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscBackupFile' -Tag 'Public' {
    BeforeAll {
        $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockNextServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockServers = @($mockServerObject, $mockNextServerObject)
        $mockBackupFile = 'C:\Backups\Sales.bak'

        Mock -CommandName New-Object -MockWith {
            return $script:mockRestoreObjects.Dequeue()
        } -ParameterFilter {
            $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
        }

        Mock -CommandName New-Object -MockWith {
            return [Microsoft.SqlServer.Management.Smo.BackupDeviceItem]::new($ArgumentList[0], $ArgumentList[1])
        } -ParameterFilter {
            $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
        }
    }

    BeforeDiscovery {
        $setupFailureCases = @(
            @{
                FailureStep = 'restore construction'
                FailureMessage = 'Simulated restore construction failure.'
                DeviceConstructionCount = 1
                DeviceInsertionCount = 0
            }
            @{
                FailureStep = 'device construction'
                FailureMessage = 'Simulated device construction failure.'
                DeviceConstructionCount = 2
                DeviceInsertionCount = 0
            }
            @{
                FailureStep = 'device addition'
                FailureMessage = 'Simulated backup device insertion failure.'
                DeviceConstructionCount = 2
                DeviceInsertionCount = 1
            }
        )

        $verificationResultCases = @(
            @{
                VerifyResult = $true
                VerifyParameters = @{}
                ExpectedFileNumber = 0
                ExpectedLoadHistory = $false
            }
            @{
                VerifyResult = $false
                VerifyParameters = @{}
                ExpectedFileNumber = 0
                ExpectedLoadHistory = $false
            }
            @{
                VerifyResult = $true
                VerifyParameters = @{ FileNumber = 2 }
                ExpectedFileNumber = 2
                ExpectedLoadHistory = $false
            }
            @{
                VerifyResult = $false
                VerifyParameters = @{ FileNumber = 2 }
                ExpectedFileNumber = 2
                ExpectedLoadHistory = $false
            }
            @{
                VerifyResult = $true
                VerifyParameters = @{ LoadHistory = $true }
                ExpectedFileNumber = 0
                ExpectedLoadHistory = $true
            }
        )
    }

    Context 'When <FailureStep> fails for the first server' -ForEach $setupFailureCases {
        BeforeAll {
            Mock -CommandName New-Object -MockWith {
                $restore = $script:mockRestoreObjects.Dequeue()

                if ($FailureStep -eq 'restore construction' -and $script:mockRestoreObjects.Count -eq 1)
                {
                    throw [System.InvalidOperationException]::new($FailureMessage)
                }

                return $restore
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }

            Mock -CommandName New-Object -MockWith {
                if ($FailureStep -eq 'device construction' -and $script:mockRestoreObjects.Count -eq 1)
                {
                    throw [System.InvalidOperationException]::new($FailureMessage)
                }

                return [Microsoft.SqlServer.Management.Smo.BackupDeviceItem]::new($ArgumentList[0], $ArgumentList[1])
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
            }
        }

        BeforeEach {
            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestore.MockSqlVerifyResult = $true
            $mockRestore.Devices.MockShouldThrowOnInsertItem = $FailureStep -eq 'device addition'

            $mockNextRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockNextRestore.MockSqlVerifyResult = $true

            $script:mockRestoreObjects = [System.Collections.Generic.Queue[Microsoft.SqlServer.Management.Smo.Restore]]::new()
            $script:mockRestoreObjects.Enqueue($mockRestore)
            $script:mockRestoreObjects.Enqueue($mockNextRestore)
        }

        It 'Should report the setup failure and verify only the next server' {
            $records = @($mockServers | Test-SqlDscBackupFile -BackupFile $mockBackupFile -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.GetBaseException().Message | Should-Be $FailureMessage
            $result.Count | Should-Be 2
            $result[0] | Should-BeFalse
            $result[1] | Should-BeTrue

            Should-Invoke -CommandName New-Object -Exactly -Times 2 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }
            Should-Invoke -CommandName New-Object -Exactly -Times $DeviceConstructionCount -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
            }
            $mockRestore.Devices.MockInsertItemCalled | Should-Be $DeviceInsertionCount
            $mockRestore.MockSqlVerifyCalled | Should-Be 0
            $mockNextRestore.Devices.MockInsertItemCalled | Should-Be 1
            $mockNextRestore.MockSqlVerifyCalled | Should-Be 1
            $mockNextRestore.MockSqlVerifyServer | Should-Be $mockNextServerObject
        }

        It 'Should let a guarded caller catch the setup failure before verification' {
            $caughtError = $null
            $result = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                $mockServers | Test-SqlDscBackupFile -BackupFile $mockBackupFile -ErrorAction 'Stop' |
                    ForEach-Object -Process { $result.Add($_) }
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $caughtError.Exception.GetBaseException().Message | Should-Be $FailureMessage
            $result.Count | Should-Be 0

            Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Restore'
            }

            if ($FailureStep -eq 'restore construction')
            {
                Should-NotInvoke -CommandName New-Object -ParameterFilter {
                    $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
                }
            }
            else
            {
                Should-Invoke -CommandName New-Object -Exactly -Times 1 -Scope It -ParameterFilter {
                    $TypeName -eq 'Microsoft.SqlServer.Management.Smo.BackupDeviceItem'
                }
            }

            $mockRestore.Devices.MockInsertItemCalled | Should-Be $DeviceInsertionCount
            $mockRestore.MockSqlVerifyCalled | Should-Be 0
            $mockNextRestore.Devices.MockInsertItemCalled | Should-Be 0
            $mockNextRestore.MockSqlVerifyCalled | Should-Be 0
        }
    }

    Context 'When verification completes' {
        It 'Should return <VerifyResult> and forward the verification options' -ForEach $verificationResultCases {
            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestore.MockSqlVerifyResult = $VerifyResult
            $script:mockRestoreObjects = [System.Collections.Generic.Queue[Microsoft.SqlServer.Management.Smo.Restore]]::new()
            $script:mockRestoreObjects.Enqueue($mockRestore)

            $parameters = @{
                ServerObject = $mockServerObject
                BackupFile = $mockBackupFile
                ErrorAction = 'Stop'
            } + $VerifyParameters

            $result = @(Test-SqlDscBackupFile @parameters)

            $result.Count | Should-Be 1
            ($result[0] -is [System.Boolean]) | Should-BeTrue
            $result[0] | Should-Be $VerifyResult
            $mockRestore.Devices.MockInsertItemCalled | Should-Be 1
            $mockRestore.MockSqlVerifyCalled | Should-Be 1
            $mockRestore.MockSqlVerifyServer | Should-Be $mockServerObject
            $mockRestore.MockSqlVerifyDevice.Name | Should-Be $mockBackupFile
            $mockRestore.MockSqlVerifyDevice.DeviceType | Should-Be ([Microsoft.SqlServer.Management.Smo.DeviceType]::File)
            $mockRestore.MockSqlVerifyFileNumber | Should-Be $ExpectedFileNumber
            $mockRestore.MockSqlVerifyLoadHistory | Should-Be $ExpectedLoadHistory
        }
    }

    Context 'When SqlVerify throws an exception for the first server' {
        BeforeAll {
            $mockVerificationError = 'Simulated SqlVerify() failure for testing purposes.'
        }

        BeforeEach {
            $mockRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockRestore.MockShouldThrowOnSqlVerify = $true

            $mockNextRestore = [Microsoft.SqlServer.Management.Smo.Restore]::new()
            $mockNextRestore.MockSqlVerifyResult = $true

            $script:mockRestoreObjects = [System.Collections.Generic.Queue[Microsoft.SqlServer.Management.Smo.Restore]]::new()
            $script:mockRestoreObjects.Enqueue($mockRestore)
            $script:mockRestoreObjects.Enqueue($mockNextRestore)
        }

        It 'Should report the verification failure and verify the next server' {
            $records = @($mockServers | Test-SqlDscBackupFile -BackupFile $mockBackupFile -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be 'TSBF0004,Test-SqlDscBackupFile'
            $commandErrors[0].TargetObject | Should-Be $mockBackupFile
            $commandErrors[0].Exception.GetBaseException().Message | Should-Be $mockVerificationError
            $result.Count | Should-Be 2
            $result[0] | Should-BeFalse
            $result[1] | Should-BeTrue

            $mockRestore.Devices.MockInsertItemCalled | Should-Be 1
            $mockRestore.MockSqlVerifyCalled | Should-Be 1
            $mockRestore.MockSqlVerifyServer | Should-Be $mockServerObject
            $mockNextRestore.Devices.MockInsertItemCalled | Should-Be 1
            $mockNextRestore.MockSqlVerifyCalled | Should-Be 1
            $mockNextRestore.MockSqlVerifyServer | Should-Be $mockNextServerObject
        }

        It 'Should let a guarded caller catch the verification failure' {
            $caughtError = $null
            $result = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                $mockServers | Test-SqlDscBackupFile -BackupFile $mockBackupFile -ErrorAction 'Stop' |
                    ForEach-Object -Process { $result.Add($_) }
            }
            catch [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'TSBF0004,Test-SqlDscBackupFile'
            $caughtError.TargetObject | Should-Be $mockBackupFile
            $caughtError.Exception.GetBaseException().Message | Should-Be $mockVerificationError
            $result.Count | Should-Be 0

            $mockRestore.Devices.MockInsertItemCalled | Should-Be 1
            $mockRestore.MockSqlVerifyCalled | Should-Be 1
            $mockNextRestore.Devices.MockInsertItemCalled | Should-Be 0
            $mockNextRestore.MockSqlVerifyCalled | Should-Be 0
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-SqlDscBackupFile').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscBackupFile'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-BackupFile] <string> [[-FileNumber] <int>] [-LoadHistory] [<CommonParameters>]'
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
                MockCommandName                = 'Test-SqlDscBackupFile'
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
                MockCommandName   = 'Test-SqlDscBackupFile'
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
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscBackupFile').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }
}
