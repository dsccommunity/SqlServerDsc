[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Backup-SqlDscRSEncryptionKey' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Backup-SqlDscRSEncryptionKey'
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
                MockCommandName                = 'Backup-SqlDscRSEncryptionKey'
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

        It 'Should have ConfirmImpact set to Low' {
            $mockCmdletBinding = (Get-Command -Name 'Backup-SqlDscRSEncryptionKey').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Low'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Backup-SqlDscRSEncryptionKey').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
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
            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
        }

        It 'Should back up a local path without creating a drive' {
            $testPath = Join-Path -Path $TestDrive -ChildPath 'RSKey.snk'

            $backupParameters = @{
                Password   = $mockPassword
                Path       = $testPath
                Credential = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)
                Confirm    = $false
            }

            $null = $mockCimInstance | Backup-SqlDscRSEncryptionKey @backupParameters

            Should-NotInvoke -CommandName New-PSDrive
            Should-NotInvoke -CommandName Remove-PSDrive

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

    BeforeDiscovery {
        $cimFailures = @(
            @{
                FailureType      = 'provider result'
                MockException    = $null
                ExpectedAttempts = 3
                ExpectedType     = [System.Exception]
                ExpectedMessage  = '*Backup declined*'
            }
            @{
                FailureType      = 'invocation exception'
                MockException    = [System.InvalidOperationException]::new('Connection failed')
                ExpectedAttempts = 1
                ExpectedType     = [System.InvalidOperationException]
                ExpectedMessage  = 'Connection failed'
            }
        )
    }

    Context 'When backup fails with a CIM <FailureType>' -ForEach $cimFailures {
        BeforeAll {
            # Use a stub signature that accepts the mock configuration on all platforms.
            $mockCimModule = New-Module -Name 'BackupRsEncryptionKeyCimStub' -ScriptBlock {
                function Invoke-CimMethod
                {
                    [CmdletBinding()]
                    param
                    (
                        [Parameter(ValueFromPipeline = $true)]
                        [System.Object]
                        $InputObject,

                        [Parameter()]
                        [System.String]
                        $MethodName,

                        [Parameter()]
                        [System.Collections.Hashtable]
                        $Arguments
                    )

                    throw 'Unmocked Invoke-CimMethod call.'
                }
            }
            Import-Module -ModuleInfo $mockCimModule -Global

            $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force
            $backupParameters = @{
                Configuration = [PSCustomObject] @{ InstanceName = 'SSRS' }
                Password      = $mockPassword
                Path          = Join-Path -Path $TestDrive -ChildPath 'FailedExport.snk'
                Credential    = [System.Management.Automation.PSCredential]::new('TestUser', $mockPassword)
                Confirm       = $false
                PassThru      = $true
            }

            Mock -CommandName Split-Path -ParameterFilter { $Parent } -MockWith {
                return '\\Server\Share'
            }

            Mock -CommandName New-PSDrive
            Mock -CommandName Remove-PSDrive
            Mock -CommandName Invoke-CimMethod -MockWith {
                if ($MockException)
                {
                    throw $MockException
                }

                return [PSCustomObject] @{
                    HRESULT = 1
                    Error   = 'Backup declined'
                    KeyFile = [System.Byte[]] @(1, 2, 3)
                }
            }
            Mock -CommandName Start-Sleep
        }

        AfterAll {
            Remove-Module -ModuleInfo $mockCimModule
        }

        It 'Should preserve the underlying failure for a guarded caller' {
            $backupError = $null
            $backupOutput = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                Backup-SqlDscRSEncryptionKey @backupParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $backupOutput.Add($_) }
            }
            catch
            {
                $backupError = $_
            }

            $backupOutput.Count | Should-Be 0
            $backupError.FullyQualifiedErrorId | Should-Be 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'
            $backupError.Exception.InnerException | Should-HaveType $ExpectedType
            $backupError.Exception.InnerException.Message | Should-BeLikeString $ExpectedMessage
            Test-Path -LiteralPath $backupParameters.Path | Should-BeFalse
            Should-NotInvoke -CommandName New-PSDrive
            Should-NotInvoke -CommandName Remove-PSDrive
            Should-Invoke -CommandName Invoke-CimMethod -Exactly -Times $ExpectedAttempts -Scope It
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

        BeforeDiscovery {
            $shareFailures = @(
                @{
                    Stage                = 'file write'
                    Location             = 'MissingFolder/Key.snk'
                    ExpectedPrimaryError = '*MissingFolder*'
                }
                @{
                    Stage                = 'drive removal'
                    Location             = 'FailedCleanup.snk'
                    CleanupFails         = $true
                    ExpectedPrimaryError = 'Drive removal failed'
                    FileWritten          = $true
                }
                @{
                    Stage                = 'file write and drive removal'
                    Location             = 'MissingFolder/Key.snk'
                    CleanupFails         = $true
                    ExpectedPrimaryError = '*MissingFolder*'
                    ExpectedCleanupError = '*Drive removal failed*'
                }
                @{
                    Stage                = 'drive acquisition'
                    Location             = 'FailedDrive.snk'
                    AcquisitionFails     = $true
                    ExpectedPrimaryError = 'Drive already exists'
                }
            )
        }

        Context 'When the <Stage> fails' -ForEach $shareFailures {
            BeforeAll {
                $backupParameters = $mockParameters + @{
                    Path     = Join-Path -Path $TestDrive -ChildPath $Location
                    PassThru = $true
                }

                if ($AcquisitionFails)
                {
                    Mock -CommandName New-PSDrive -MockWith {
                        throw 'Drive already exists'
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
                    $backupParameters.Configuration
                    [PSCustomObject] @{ InstanceName = 'SecondInstance' }
                )
                $pipelineParameters = $backupParameters.Clone()
                $pipelineParameters.Remove('Configuration')

                $failure = { $configurations | Backup-SqlDscRSEncryptionKey @pipelineParameters } | Should-Throw

                $failure.FullyQualifiedErrorId | Should-Be 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'
                $failure.Exception.InnerException.Message | Should-BeLikeString $ExpectedPrimaryError
                Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It

                if ($ExpectedCleanupError)
                {
                    $failure.Exception.Message | Should-BeLikeString $ExpectedCleanupError
                }

                Test-Path -LiteralPath $backupParameters.Path | Should-Be ([System.Boolean] $FileWritten)

                if ($AcquisitionFails)
                {
                    Should-NotInvoke -CommandName Remove-PSDrive
                }
                else
                {
                    Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It
                }
            }

            It 'Should let a guarded caller catch the failure without emitting PassThru output' {
                $backupError = $null
                $output = [System.Collections.Generic.List[System.Object]]::new()

                try
                {
                    Backup-SqlDscRSEncryptionKey @backupParameters -ErrorAction 'Stop' |
                        ForEach-Object -Process { $output.Add($_) }
                }
                catch
                {
                    $backupError = $_
                }

                $output.Count | Should-Be 0
                $backupError.FullyQualifiedErrorId | Should-Be 'BSRSEK0001,Backup-SqlDscRSEncryptionKey'
                $backupError.Exception.InnerException.Message | Should-BeLikeString $ExpectedPrimaryError

                if ($ExpectedCleanupError)
                {
                    $backupError.Exception.Message | Should-BeLikeString $ExpectedCleanupError
                }

                Test-Path -LiteralPath $backupParameters.Path | Should-Be ([System.Boolean] $FileWritten)

                if ($AcquisitionFails)
                {
                    Should-NotInvoke -CommandName Remove-PSDrive
                }
                else
                {
                    Should-Invoke -CommandName Remove-PSDrive -Exactly -Times 1 -Scope It
                }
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
