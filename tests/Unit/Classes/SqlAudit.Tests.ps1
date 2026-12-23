<#
    .SYNOPSIS
        Unit test for SqlAudit DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $stateCases = @(
        @{
            CurrentState = 'Absent'
            DesiredState = 'Present'
            Options      = @{ LogType = 'ApplicationLog' }
            Scenario     = 'LogType'
        }
        @{
            CurrentState = 'Absent'
            DesiredState = 'Absent'
            Options      = @{}
            Scenario     = 'keys only'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Absent'
            Options      = @{}
            Scenario     = 'keys only'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Present'
            Options      = @{ LogType = 'ApplicationLog' }
            Scenario     = 'LogType'
        }
        @{
            CurrentState = 'Absent'
            DesiredState = 'Absent'
            Options      = @{ LogType = 'ApplicationLog' }
            Scenario     = 'LogType'
        }
        @{
            CurrentState = 'Present'
            DesiredState = 'Absent'
            Options      = @{ LogType = 'ApplicationLog' }
            Scenario     = 'LogType'
        }
    )
}

BeforeAll {
    $initializeMockResource = {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        $mockServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{}

        if ($CurrentState -eq 'Present')
        {
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'TestAudit')
            $mockAudit.DestinationType = 'ApplicationLog'
            $mockServer.Audits[$mockAudit.Name] = $mockAudit
        }

        $mockProperties = @{
            Name         = 'TestAudit'
            InstanceName = 'NamedInstance'
            Ensure       = $DesiredState
        }

        $script:mockResource = [SqlAudit] ($mockProperties + $Options)
        $script:mockResource.SqlServerObject = $mockServer
    }
}

Describe 'SqlAudit' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = [SqlAudit]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAudit]::new()
                $instance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAudit]::new()
                $instance.GetType().Name | Should-Be 'SqlAudit'
            }
        }
    }
}

Describe 'SqlAudit\Get()' -Tag 'Get' {
    Context 'When the system is in the desired state' {
        Context 'When having a File audit with default values' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlAuditInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Name         = 'MockAuditName'
                                InstanceName = 'NamedInstance'
                                Path         = 'C:\Temp'
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlAuditInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'MockAuditName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy
                    $currentState.Reasons | Should-BeFalsy

                    $currentState.Path | Should-Be 'C:\Temp'
                }
            }

            Context 'When using parameter Credential' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance.Credential = [System.Management.Automation.PSCredential]::new(
                            'MyCredentialUserName',
                            [SecureString]::new()
                        )

                        <#
                            This mocks the method GetCurrentState().

                            Method Get() will call the base method Get() which will
                            call back to the derived class method GetCurrentState()
                            to get the result to return from the derived method Get().
                        #>
                        $script:mockSqlAuditInstance |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                                return [System.Collections.Hashtable] @{
                                    Name         = 'MockAuditName'
                                    InstanceName = 'NamedInstance'
                                    Path         = 'C:\Temp'
                                    Credential   = $this.Credential
                                }
                            } -PassThru |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                                return
                            } -PassThru |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                                return
                            }
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $currentState = $script:mockSqlAuditInstance.Get()

                        $currentState.InstanceName | Should-Be 'NamedInstance'
                        $currentState.Name | Should-Be 'MockAuditName'
                        $currentState.ServerName | Should-Be (Get-ComputerName)
                        $currentState.Reasons | Should-BeFalsy

                        $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])
                        $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'

                        $currentState.Path | Should-Be 'C:\Temp'
                    }
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When property Path have the wrong value for a File audit' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\NewFolder'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlAuditInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                Name         = 'MockAuditName'
                                InstanceName = 'NamedInstance'
                                Path         = 'C:\Temp'
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        }
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlAuditInstance.Get()

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.Name | Should-Be 'MockAuditName'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Credential | Should-BeFalsy

                    $currentState.Path | Should-Be 'C:\Temp'

                    $currentState.Reasons | Should-BeCollection -Count 1
                    $currentState.Reasons[0].Code | Should-Be 'SqlAudit:SqlAudit:Path'
                    $currentState.Reasons[0].Phrase | Should-Be 'The property Path should be "C:\NewFolder", but was "C:\Temp"'
                }
            }
        }
    }

    Context 'When the audit is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource
        }

        It 'Should report <CurrentState>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockResource.Get()

                $result.Name | Should-Be 'TestAudit'
                $result.Ensure | Should-Be $CurrentState
            }
        }
    }
}

Describe 'SqlAudit\Set()' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockSqlAuditInstance = [SqlAudit] @{
                Name         = 'MockAuditName'
                InstanceName = 'NamedInstance'
                Path         = 'C:\Temp'
            } |
                # Mock method Modify which is called by the base method Set().
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                    $script:mockMethodModifyCallCount += 1
                } -PassThru
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodModifyCallCount = 0
            $script:mockMethodTestCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $true
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 0
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $false
                    }

                $script:mockSqlAuditInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Path'
                        ExpectedValue = 'C:\NewFolder'
                        ActualValue   = 'C:\Path'
                    }
                )
            }
        }

        It 'Should call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 1
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the audit is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource

            InModuleScope -ScriptBlock {
                $script:mockChanges = @()
                $script:mockResource | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                    $script:mockChanges += $args[0]
                }
            }
        }

        It 'Should call Modify only for a change in Ensure' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = $script:mockResource.Set()

                if ($CurrentState -eq $DesiredState)
                {
                    $script:mockChanges.Count | Should-Be 0
                }
                else
                {
                    $script:mockChanges.Count | Should-Be 1
                    $script:mockChanges[0].Ensure | Should-Be $DesiredState

                    if ($DesiredState -eq 'Absent')
                    {
                        $script:mockChanges[0].Count | Should-Be 1
                    }
                }
            }
        }
    }

    Context 'When the audit collection is unavailable' -Tag 'Lifecycle' {
        It 'Should stop Set before Modify' {
            InModuleScope -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockServer | Add-Member -NotePropertyName Audits -NotePropertyValue $null
                $mockResource = [SqlAudit] @{
                    Name          = 'TestAudit'
                    InstanceName  = 'NamedInstance'
                    Ensure        = 'Present'
                    LogType       = 'ApplicationLog'
                }

                $mockResource.SqlServerObject = $mockServer
                $script:mockModifyCalls = 0
                $mockResource | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                    $script:mockModifyCalls += 1
                }

                $expectedMessage = $mockResource.localizedData.EvaluateServerAudit -f 'TestAudit', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Set() } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $script:mockModifyCalls | Should-Be 0
            }
        }
    }
}

Describe 'SqlAudit\Test()' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockSqlAuditInstance = [SqlAudit] @{
                Name         = 'MockAuditName'
                InstanceName = 'NamedInstance'
                Path         = 'C:\Temp'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodGetCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance.Test() | Should-BeTrue

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }

                $script:mockSqlAuditInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Path'
                        ExpectedValue = 'C:\Temp'
                        ActualValue   = 'C:\WrongFolder'
                    }
                )
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance.Test() | Should-BeFalse

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When the audit is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource
        }

        It 'Should compare the current state with <DesiredState>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockResource.Test()

                if ($CurrentState -eq $DesiredState)
                {
                    $result | Should-BeTrue
                }
                else
                {
                    $result | Should-BeFalse
                }
            }
        }
    }
}

Describe 'SqlAudit\GetCurrentState()' -Tag 'GetCurrentState' {
    Context 'When discovery reports a non-terminating read error' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith {
                # Pester does not apply the mocked command's error action to Write-Error.
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Audit discovery failed' -ErrorId 'AuditDiscoveryFailed' -Category 'ReadError'
            }
        }

        It 'Should report the localized discovery error with its cause' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAudit] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $expectedMessage = $mockResource.localizedData.EvaluateServerAudit -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState(@{ Name = 'Sales'; InstanceName = 'NamedInstance' }) } |
                    Should-Throw -ExceptionMessage ('*{0}*Audit discovery failed*' -f $expectedMessage)

                $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
                ($failure.FullyQualifiedErrorId -split ',')[0] | Should-Be 'MachineStateIncorrect'
            }
        }
    }

    Context 'When audit is missing in the current state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance = [SqlAudit] @{
                    Name         = 'MockAuditName'
                    InstanceName = 'NamedInstance'
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru
            }

            Mock -CommandName Get-SqlDscAudit
        }

        It 'Should return the correct values' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlAuditInstance.GetCurrentState(
                    @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                    }
                )

                $currentState.InstanceName | Should-Be 'NamedInstance'
                $currentState.ServerName | Should-Be (Get-ComputerName)
                $currentState.Force | Should-BeNull
                $currentState.Credential | Should-BeFalsy
            }
        }

        Context 'When using property Credential' {
            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Credential = [System.Management.Automation.PSCredential]::new(
                        'MyCredentialUserName',
                        [SecureString]::new()
                    )

                    $currentState = $script:mockSqlAuditInstance.GetCurrentState(
                        @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Force | Should-BeNull

                    $currentState.Credential | Should-HaveType ([System.Management.Automation.PSCredential])
                    $currentState.Credential.UserName | Should-Be 'MyCredentialUserName'
                }
            }
        }
    }

    Context 'When the audit is present in the current state' {
        Context 'When the audit is of type file' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    <#
                        All file properties is set to a value in this test regardless
                        that they can not all be set at the same time in a real scenario,
                        e.g. MaximumFiles and MaximumRolloverFiles that are not allowed
                        to be set to a non-zero value at the same time.
                    #>
                    $mockAuditObject.DestinationType = 'File'
                    $mockAuditObject.FilePath = 'C:\Temp'
                    $mockAuditObject.Filter = '([server_principal_name] like ''%ADMINISTRATOR'')'
                    $mockAuditObject.MaximumFiles = 2
                    $mockAuditObject.MaximumFileSize = 2
                    $mockAuditObject.MaximumFileSizeUnit = [Microsoft.SqlServer.Management.Smo.AuditFileSizeUnit]::Mb
                    $mockAuditObject.MaximumRolloverFiles = 2
                    $mockAuditObject.OnFailure = 'Continue'
                    $mockAuditObject.QueueDelay = 1000
                    $mockAuditObject.Guid = '06962963-ddd1-4a6b-86d6-0ef8d99b8e7b'
                    $mockAuditObject.ReserveDiskSpace = $true
                    $mockAuditObject.Enabled = $true

                    return $mockAuditObject
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlAuditInstance.GetCurrentState(
                        @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Force | Should-BeNull
                    $currentState.Credential | Should-BeFalsy

                    $currentState.LogType | Should-BeFalsy
                    $currentState.Path | Should-Be 'C:\Temp'
                    $currentState.AuditFilter | Should-Be '([server_principal_name] like ''%ADMINISTRATOR'')'
                    $currentState.MaximumFiles | Should-Be 2
                    $currentState.MaximumFileSize | Should-Be 2
                    $currentState.MaximumFileSizeUnit | Should-Be 'Megabyte'
                    $currentState.MaximumRolloverFiles | Should-Be 2
                    $currentState.ReserveDiskSpace | Should-BeTrue
                    $currentState.OnFailure | Should-Be 'Continue'
                    $currentState.QueueDelay | Should-Be 1000
                    $currentState.AuditGuid | Should-Be '06962963-ddd1-4a6b-86d6-0ef8d99b8e7b'
                    $currentState.Enabled | Should-BeTrue
                }
            }
        }

        Context 'When the audit is of type log' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    <#
                        All file properties is set to a value in this test regardless
                        that they can not all be set at the same time in a real scenario,
                        e.g. MaximumFiles and MaximumRolloverFiles that are not allowed
                        to be set to a non-zero value at the same time.
                    #>
                    $mockAuditObject.DestinationType = 'SecurityLog'
                    $mockAuditObject.Filter = '([server_principal_name] like ''%ADMINISTRATOR'')'
                    $mockAuditObject.OnFailure = 'Continue'
                    $mockAuditObject.QueueDelay = 1000
                    $mockAuditObject.Guid = '06962963-ddd1-4a6b-86d6-0ef8d99b8e7b'
                    $mockAuditObject.Enabled = $true

                    return $mockAuditObject
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlAuditInstance.GetCurrentState(
                        @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                        }
                    )

                    $currentState.InstanceName | Should-Be 'NamedInstance'
                    $currentState.ServerName | Should-Be (Get-ComputerName)
                    $currentState.Force | Should-BeNull
                    $currentState.Credential | Should-BeFalsy

                    $currentState.LogType | Should-Be 'SecurityLog'
                    $currentState.Path | Should-BeFalsy
                    $currentState.AuditFilter | Should-Be '([server_principal_name] like ''%ADMINISTRATOR'')'
                    $currentState.MaximumFiles | Should-Be 0
                    $currentState.MaximumFileSize | Should-Be 0
                    $currentState.MaximumFileSizeUnit | Should-BeFalsy
                    $currentState.MaximumRolloverFiles | Should-Be 0
                    $currentState.ReserveDiskSpace | Should-BeFalsy
                    $currentState.OnFailure | Should-Be 'Continue'
                    $currentState.QueueDelay | Should-Be 1000
                    $currentState.AuditGuid | Should-Be '06962963-ddd1-4a6b-86d6-0ef8d99b8e7b'
                    $currentState.Enabled | Should-BeTrue
                }
            }
        }
    }
}

Describe 'SqlAudit\Modify()' -Tag 'Modify' {
    Context 'When updating an existing application log audit' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith {
                $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new()
                $mockAudit.DestinationType = 'ApplicationLog'
                return $mockAudit
            }

            Mock -CommandName Set-SqlDscAudit
            Mock -CommandName New-SqlDscAudit
        }

        It 'Should update the queue delay without recreating the audit' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAudit] @{
                    Name         = 'Sales'
                    InstanceName = 'MSSQLSERVER'
                    LogType      = 'ApplicationLog'
                    QueueDelay   = 2000
                    Ensure       = 'Present'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $mockResource.Modify(@{ QueueDelay = 2000 })
            }

            Should-Invoke -CommandName Set-SqlDscAudit -Exactly -Times 1 -Scope It -ParameterFilter {
                $QueueDelay -eq 2000
            }

            Should-NotInvoke -CommandName New-SqlDscAudit
        }
    }

    Context 'When removing an incompatible audit fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith {
                $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new()
                $mockAudit.DestinationType = 'File'
                return $mockAudit
            }

            Mock -CommandName Remove-SqlDscAudit -MockWith {
                throw 'Removal failed'
            }

            Mock -CommandName New-SqlDscAudit
        }

        It 'Should stop before recreating the audit' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAudit] @{
                    Name         = 'Sales'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    Force        = $true
                    LogType      = 'ApplicationLog'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{ LogType = 'ApplicationLog' }) } |
                    Should-Throw -ExceptionMessage '*Removal failed*'
            }

            Should-NotInvoke -CommandName New-SqlDscAudit
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Remove-SqlDscAudit'
                Changes    = @{ Ensure = 'Absent' }
                MessageKey = 'Audit_Remove_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'Get-SqlDscAudit'
                Changes    = @{ Enabled = $true }
                MessageKey = 'EvaluateServerAudit'
            }
            @{
                Dependency = 'Set-SqlDscAudit'
                Changes    = @{ QueueDelay = 2000; Enabled = $true }
                MessageKey = 'Audit_Update_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'Set-SqlDscAudit'
                Changes    = @{ QueueDelay = 2000; Enabled = $false }
                MessageKey = 'Audit_Update_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'Enable-SqlDscAudit'
                Changes    = @{ Enabled = $true }
                MessageKey = 'Audit_Enable_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'Disable-SqlDscAudit'
                Changes    = @{ Enabled = $false }
                MessageKey = 'Audit_Disable_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'New-SqlDscAudit'
                Changes    = @{ Ensure = 'Present'; Enabled = $true }
                MessageKey = 'Audit_Add_ShouldProcessVerboseDescription'
            }
            @{
                Dependency = 'Get-DscProperty'
                Changes    = @{ Ensure = 'Present'; Enabled = $true }
                MessageKey = 'EvaluateServerAudit'
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -ne 'Get-SqlDscAudit')
            {
                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new()
                    $mockAudit.DestinationType = 'ApplicationLog'
                    return $mockAudit
                }
            }

            if ($Dependency -ne 'Set-SqlDscAudit')
            {
                Mock -CommandName Set-SqlDscAudit
            }

            Mock -CommandName Enable-SqlDscAudit
            Mock -CommandName Disable-SqlDscAudit
            Mock -CommandName $Dependency -MockWith {
                # Pester does not apply the mocked command's error action to Write-Error.
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Operation failed' -ErrorId 'AuditOperationFailed'
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlAudit] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = 'Present'
                    LogType      = 'ApplicationLog'
                    QueueDelay   = 2000
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

                if ($MessageKey -eq 'EvaluateServerAudit')
                {
                    $messageTemplate = $mockResource.localizedData[$MessageKey]
                }
                else
                {
                    $messageTemplate = $script:localizedData[$MessageKey]
                }

                $expectedMessage = $messageTemplate -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.Modify($Changes) } |
                    Should-Throw -ExceptionMessage ('*{0}*Operation failed*' -f $expectedMessage)

                $failure.CategoryInfo.Category | Should-Be 'InvalidOperation'
                ($failure.FullyQualifiedErrorId -split ',')[0] | Should-Be 'MachineStateIncorrect'
            }

            if ($Dependency -ne 'Enable-SqlDscAudit')
            {
                Should-NotInvoke -CommandName Enable-SqlDscAudit
            }

            if ($Dependency -ne 'Disable-SqlDscAudit')
            {
                Should-NotInvoke -CommandName Disable-SqlDscAudit
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When audit is present but should be absent' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Ensure       = 'Absent'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Remove-SqlDscAudit
            }

            It 'Should call the correct mock' {
                InModuleScope -ScriptBlock {
                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Ensure = 'Absent'
                            Path   = 'C:\Temp'
                        }
                    )

                    Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When audit is absent but should be present' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        } -PassThru
                }

                Mock -CommandName New-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                } -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mock' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Ensure = 'Present'
                            Path   = 'C:\Temp'
                        }
                    )

                    Should-Invoke -CommandName New-SqlDscAudit -Exactly -Scope It -Times 1
                }
            }

            Context 'When the audit should also be enabled' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance = [SqlAudit] @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                            Path         = 'C:\Temp'
                        } |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                                return [Microsoft.SqlServer.Management.Smo.Server]::new()
                            }  -PassThru
                    }

                    Mock -CommandName Enable-SqlDscAudit
                }

                It 'Should call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                Ensure  = 'Present'
                                Path    = 'C:\Temp'
                                Enabled = $true
                            }
                        )

                        Should-Invoke -CommandName New-SqlDscAudit -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Enable-SqlDscAudit -Exactly -Scope It -Times 1
                    }
                }
            }

            Context 'When the audit should also be disabled' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance = [SqlAudit] @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                            Path         = 'C:\Temp'
                        } |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                                return [Microsoft.SqlServer.Management.Smo.Server]::new()
                            }  -PassThru
                    }

                    Mock -CommandName Disable-SqlDscAudit
                }

                It 'Should call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                Ensure  = 'Present'
                                Path    = 'C:\Temp'
                                Enabled = $false
                            }
                        )

                        Should-Invoke -CommandName New-SqlDscAudit -Exactly -Scope It -Times 1
                        Should-Invoke -CommandName Disable-SqlDscAudit -Exactly -Scope It -Times 1
                    }
                }
            }

            Context 'When the neither of the parameters LogType or Path was passed' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlAuditInstance = [SqlAudit] @{
                            Name         = 'MockAuditName'
                            InstanceName = 'NamedInstance'
                        } |
                            Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                                return [Microsoft.SqlServer.Management.Smo.Server]::new()
                            }  -PassThru
                    }

                    Mock -CommandName Disable-SqlDscAudit
                }

                It 'Should call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockErrorMessage = Get-InvalidOperationRecord -Message $mockSqlAuditInstance.localizedData.CannotCreateNewAudit

                        $null = {
                            $script:mockSqlAuditInstance.Modify(
                                # This is the properties not in desired state.
                                @{
                                    Ensure  = 'Present'
                                    Enabled = $false
                                }
                            )
                        } | Should-Throw -ExceptionMessage $mockErrorMessage.Exception.Message
                    }
                }
            }
        }

        Context 'When audit should be enabled but is disabled' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Enabled      = $false
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Enable-SqlDscAudit
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Enabled = $true
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Enable-SqlDscAudit -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the audit should be disabled but is enabled' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Enabled      = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Disable-SqlDscAudit
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Enabled = $false
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Disable-SqlDscAudit -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the property <MockPropertyName> is not in desired state' -ForEach @(
            @{
                MockPropertyName  = 'Path'
                MockExpectedValue = 'C:\NewValue'
            }
            @{
                MockPropertyName  = 'AuditFilter'
                MockExpectedValue = 'object -like ''something'''
            }
            @{
                MockPropertyName  = 'MaximumFiles'
                MockExpectedValue = 2
            }
            @{
                MockPropertyName  = 'MaximumRolloverFiles'
                MockExpectedValue = 2
            }
            @{
                MockPropertyName  = 'OnFailure'
                MockExpectedValue = 'FailOperation'
            }
            @{
                MockPropertyName  = 'QueueDelay'
                MockExpectedValue = 2000
            }
            @{
                MockPropertyName  = 'AuditGuid'
                MockExpectedValue = 'cfa0d47e-bf93-41ab-bc9a-b8511acbcdd6'
            }
        ) {
            BeforeAll {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name              = 'MockAuditName'
                        InstanceName      = 'NamedInstance'
                        $MockPropertyName = $MockExpectedValue
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Set-SqlDscAudit -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mocks' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            $MockPropertyName = $MockExpectedValue
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscAudit -Exactly -ParameterFilter {
                        $PesterBoundParameters.$MockPropertyName -eq $MockExpectedValue
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When the property MaximumFileSize is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name                = 'MockAuditName'
                        InstanceName        = 'NamedInstance'
                        MaximumFileSize     = 20
                        MaximumFileSizeUnit = 'Megabyte'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Set-SqlDscAudit -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            MaximumFileSize = 20
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscAudit -Exactly -ParameterFilter {
                        $MaximumFileSize -eq 20
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When the property MaximumFileSizeUnit is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name                = 'MockAuditName'
                        InstanceName        = 'NamedInstance'
                        MaximumFileSize     = 20
                        MaximumFileSizeUnit = 'Megabyte'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Set-SqlDscAudit -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            MaximumFileSizeUnit = 'Megabyte'
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscAudit -Exactly -ParameterFilter {
                        $MaximumFileSizeUnit -eq 'Megabyte'
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When the property ReservDiskSpace is not in desired state' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name             = 'MockAuditName'
                        InstanceName     = 'NamedInstance'
                        MaximumFiles     = 20
                        ReserveDiskSpace = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    return [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )
                }

                Mock -CommandName Set-SqlDscAudit -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mocks' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            MaximumFileSizeUnit = 'Megabyte'
                        }
                    )

                    Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SqlDscAudit -Exactly -ParameterFilter {
                        $ReserveDiskSpace -eq $true
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When trying to change a File audit property when audit type is of a Log-type' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        MaximumFiles = 20
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    $mockAuditObject.DestinationType = 'SecurityLog'

                    return $mockAuditObject
                }

                Mock -CommandName Set-SqlDscAudit -RemoveParameterValidation 'Path'
            }

            It 'Should call the correct mocks' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        $mockSqlAuditInstance.localizedData.AuditOfWrongTypeForUseWithProperty -f 'SecurityLog'
                    )

                    $null = {
                        $script:mockSqlAuditInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                MaximumFiles = 20
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockErrorMessage.Exception.Message
                }
            }
        }

        Context 'When trying to change Path but audit type is of a Log-type' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                        Force        = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'CreateAudit' -Value {
                            $script:mockMethodCreateAuditCallCount += 1
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    $mockAuditObject.DestinationType = 'SecurityLog'

                    return $mockAuditObject
                }

                Mock -CommandName Remove-SqlDscAudit
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockMethodCreateAuditCallCount = 0
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            Path = 'C:\Temp'
                        }
                    )

                    Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 1

                    $script:mockMethodCreateAuditCallCount | Should-Be 1
                }
            }
        }

        Context 'When trying to change LogType but audit type is a File-type' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        LogType      = 'ApplicationLog'
                        Force        = $true
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'CreateAudit' -Value {
                            $script:mockMethodCreateAuditCallCount += 1
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    $mockAuditObject.DestinationType = 'File'

                    return $mockAuditObject
                }

                Mock -CommandName Remove-SqlDscAudit
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockMethodCreateAuditCallCount = 0
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance.Modify(
                        # This is the properties not in desired state.
                        @{
                            LogType = 'ApplicationLog'
                        }
                    )

                    Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 1

                    $script:mockMethodCreateAuditCallCount | Should-Be 1
                }
            }
        }

        Context 'When trying to change Path but audit type is of a Log-type and Force is not set to $true' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    } |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                            return [Microsoft.SqlServer.Management.Smo.Server]::new()
                        }  -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'CreateAudit' -Value {
                            $script:mockMethodCreateAuditCallCount += 1
                        } -PassThru
                }

                Mock -CommandName Get-SqlDscAudit -MockWith {
                    $mockAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new(
                        ([Microsoft.SqlServer.Management.Smo.Server]::new()),
                        'MockAuditName'
                    )

                    $mockAuditObject.DestinationType = 'SecurityLog'

                    return $mockAuditObject
                }

                Mock -CommandName Remove-SqlDscAudit
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockMethodCreateAuditCallCount = 0
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        $script:mockSqlAuditInstance.localizedData.AuditIsWrongType
                    )

                    $null = {
                        $script:mockSqlAuditInstance.Modify(
                            # This is the properties not in desired state.
                            @{
                                Path = 'C:\Temp'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockErrorMessage.Exception.Message

                    $script:mockMethodCreateAuditCallCount | Should-Be 0
                }

                Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 0
            }
        }
    }
}

Describe 'SqlAudit\AssertProperties()' -Tag 'AssertProperties' {
    Context 'When the audit path cannot be checked' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                throw 'Access denied'
            }
        }

        It 'Should preserve the path lookup error' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAudit] @{ Name = 'Sales' }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.AssertProperties(@{ Path = $TestDrive }) } |
                    Should-Throw -ExceptionMessage '*Access denied*'
            }
        }
    }

    Context 'When the path does not exist' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlAuditInstance = [SqlAudit] @{
                    Name         = 'MockAuditName'
                    InstanceName = 'NamedInstance'
                    Path         = 'C:\Temp'
                }
            }

            Mock -CommandName Test-Path -MockWith {
                return $false
            }
        }

        It 'Should throw the correct error for Get()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.PathInvalid -f 'C:\Temp'

                $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'Path').Message

                $null = { $script:mockSqlAuditInstance.Get() } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        It 'Should throw the correct error for Set()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.PathInvalid -f 'C:\Temp'

                $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'Path').Message

                $null = { $script:mockSqlAuditInstance.Set() } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        It 'Should throw the correct error for Test()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.PathInvalid -f 'C:\Temp'

                $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'Path').Message

                $null = { $script:mockSqlAuditInstance.Test() } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    <#
        These tests just check for the string localized ID. Since the error is part
        of a command outside of SqlServerDsc, a small changes to the localized
        string should not fail these tests.
    #>
    Context 'When passing mutually exclusive parameters' {
        Context 'When passing MaximumFiles and MaximumRolloverFiles' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = {
                        $mockSqlAuditInstance.AssertProperties(
                            @{
                                MaximumFiles         = 2
                                MaximumRolloverFiles = 2
                            }
                        )
                    } | Should-Throw -ExceptionMessage '*DRC0010*'
                }
            }
        }

        Context 'When passing LogType and a File audit property' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                    }
                }
            }

            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockPropertyName = 'Path'
                    }
                    @{
                        MockPropertyName = 'MaximumFiles'
                    }
                    @{
                        MockPropertyName = 'MaximumFileSize'
                    }
                    @{
                        MockPropertyName = 'MaximumFileSizeUnit'
                    }
                    @{
                        MockPropertyName = 'MaximumRolloverFiles'
                    }
                    @{
                        MockPropertyName = 'ReserveDiskSpace'
                    }
                )
            }

            It 'Should throw the correct error for property ''<MockPropertyName>''' -ForEach $testCases {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = {
                        $mockSqlAuditInstance.AssertProperties(
                            @{
                                LogType           = 'SecurityLog'
                                $MockPropertyName = 'AnyValue'
                            }
                        )
                    } | Should-Throw -ExceptionMessage '*DRC0010*'
                }
            }
        }

        Context 'When passing just one of either MaximumFileSize and MaximumFileSizeUnit' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }
                }
            }

            It 'Should throw the correct error for property ''<MockPropertyName>''' -ForEach @(
                @{
                    MockPropertyName = 'MaximumFileSize'
                }
                @{
                    MockPropertyName = 'MaximumFileSizeUnit'
                }
            ) {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.BothFileSizePropertiesMustBeSet

                    $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'MaximumFileSize, MaximumFileSizeUnit').Message

                    $null = {
                        $mockSqlAuditInstance.AssertProperties(
                            @{
                                $MockPropertyName = 'AnyValue'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }

        Context 'When passing MaximumFileSize with a value of 1' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.MaximumFileSizeValueInvalid

                    $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'MaximumFileSize').Message

                    $null = {
                        $mockSqlAuditInstance.AssertProperties(
                            @{
                                MaximumFileSize     = 1
                                MaximumFileSizeUnit = 'Megabyte'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }

        Context 'When passing QueueDelay with an invalid value' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }
                }
            }

            BeforeDiscovery {
                $testCases = @(
                    @{
                        MockQueueDelayValue = 1
                    }
                    @{
                        MockQueueDelayValue = 457
                    }
                    @{
                        MockQueueDelayValue = 800
                    }
                    @{
                        MockQueueDelayValue = 999
                    }
                )
            }

            It 'Should throw the correct error with value <MockQueueDelayValue>' -ForEach $testCases {
                InModuleScope -Parameters $_ -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.QueueDelayValueInvalid

                    $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'QueueDelay').Message

                    $null = {
                        $mockSqlAuditInstance.AssertProperties(
                            @{
                                QueueDelay = $MockQueueDelayValue
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }

        Context 'When passing ReserveDiskSpace without passing MaximumFiles' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlAuditInstance = [SqlAudit] @{
                        Name         = 'MockAuditName'
                        InstanceName = 'NamedInstance'
                        Path         = 'C:\Temp'
                    }
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:mockSqlAuditInstance.localizedData.ReservDiskSpaceWithoutMaximumFiles

                    $mockErrorMessage = [System.ArgumentException]::new($mockErrorMessage, 'ReserveDiskSpace').Message

                    $mockParameters = @{
                        MaximumFileSize     = 10
                        MaximumFileSizeUnit = 'Megabyte'
                        ReserveDiskSpace    = $true
                    }

                    $null = { $script:mockSqlAuditInstance.AssertProperties($mockParameters) } | Should-Throw -ExceptionMessage $mockErrorMessage
                }
            }
        }
    }
}
