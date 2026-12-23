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
