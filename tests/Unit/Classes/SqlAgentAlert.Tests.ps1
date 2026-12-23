[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $stateCases = @(
        @{
            CurrentState = 'Absent'
            DesiredState = 'Present'
            Options      = @{ Severity = 16 }
            Scenario     = 'Severity'
        }
        @{
            CurrentState = 'Absent'
            DesiredState = 'Present'
            Options      = @{ MessageId = 50001 }
            Scenario     = 'MessageId'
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
            Options      = @{ Severity = 16 }
            Scenario     = 'Severity'
        }
    )
}

BeforeAll {
    $initializeMockResource = {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()

        if ($CurrentState -eq 'Present')
        {
            $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new($mockServer.JobServer, 'TestAlert')
            $mockAlert.Severity = 16
            $mockServer.JobServer.Alerts.Add($mockAlert)
        }

        $mockProperties = @{
            Name         = 'TestAlert'
            InstanceName = 'NamedInstance'
            Ensure       = $DesiredState
        }

        $script:mockResource = [SqlAgentAlert] ($mockProperties + $Options)
        $script:mockResource.SqlServerObject = $mockServer
    }
}

Describe 'SqlAgentAlert' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = [SqlAgentAlert]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.GetType().Name | Should-Be 'SqlAgentAlert'
            }
        }

        It 'Should be able to set and get the Name property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.Name = 'TestAlert'
                $instance.Name | Should-Be 'TestAlert'
            }
        }

        It 'Should be able to set and get the InstanceName property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.InstanceName = 'MSSQLSERVER'
                $instance.InstanceName | Should-Be 'MSSQLSERVER'
            }
        }

        It 'Should be able to set and get the ServerName property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.ServerName = 'TestServer'
                $instance.ServerName | Should-Be 'TestServer'
            }
        }

        It 'Should be able to set and get the Ensure property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.Ensure = 'Present'
                $instance.Ensure | Should-Be 'Present'
            }
        }

        It 'Should be able to set and get the Severity property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.Severity = 16
                $instance.Severity | Should-Be 16
            }
        }

        It 'Should be able to set and get the MessageId property' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert]::new()
                $instance.MessageId = 50001
                $instance.MessageId | Should-Be 50001
            }
        }
    }
}

Describe 'SqlAgentAlert\Get()' -Tag 'Get' {
    Context 'When the alert exists' {
        BeforeAll {
            Mock -CommandName 'Get-SqlDscAgentAlert' -MockWith {
                return [PSCustomObject] @{
                    Name     = 'TestAlert'
                    Severity = 16
                }
            }

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Severity     = 17
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                        return
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                        return
                    } -PassThru
            }
        }

        It 'Should return current state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = $script:mockInstance.Get()

                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestAlert'
                $result.Ensure | Should-Be 'Present'
                $result.Severity | Should-Be 16
            }
        }
    }


    Context 'When the alert does not exist' {
        BeforeAll {
            Mock -CommandName 'Get-SqlDscAgentAlert' -MockWith {
                return $null
            }

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Severity     = 17
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                        return
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                        return
                    } -PassThru
            }
        }

        It 'Should return absent state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = $script:mockInstance.Get()

                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestAlert'
                $result.Ensure | Should-Be 'Absent'
            }
        }
    }

    Context 'When alert exists with MessageId' {
        BeforeAll {
            Mock -CommandName 'Get-SqlDscAgentAlert' -MockWith {
                return [PSCustomObject] @{
                    Name      = 'TestAlert'
                    Severity  = 0
                    MessageId = 50001
                }
            }

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    MessageId    = 50002
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                        return
                    } -PassThru |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                        return
                    } -PassThru
            }
        }

        It 'Should return current state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = $script:mockInstance.Get()

                $result | Should-BeTruthy
                $result.Name | Should-Be 'TestAlert'
                $result.Ensure | Should-Be 'Present'
                $result.MessageId | Should-Be 50001
                $result.Severity | Should-BeFalsy
            }
        }
    }

    Context 'When the alert is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
        BeforeAll {
            InModuleScope -Parameters $_ -ScriptBlock $initializeMockResource
        }

        It 'Should report <CurrentState>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockResource.Get()

                $result.Name | Should-Be 'TestAlert'
                $result.Ensure | Should-Be $CurrentState
            }
        }
    }
}

Describe 'SqlAgentAlert\Test()' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockInstance = [SqlAgentAlert] @{
                Name         = 'TestAlert'
                InstanceName = 'MSSQLSERVER'
                Ensure       = 'Present'
                Severity     = 16
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodGetCallCount = 0
        }
    }

    Context 'When alert exists and is in desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance.Test() | Should-BeTrue

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When alert does not exist but should be present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance |
                    # Mock method Get() which is called by the base method Test()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                        $script:mockMethodGetCallCount += 1
                    }

                $script:mockInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'Ensure'
                        ExpectedValue = 'Present'
                        ActualValue   = 'Absent'
                    }
                )
            }
        }

        It 'Should return false' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance.Test() | Should-BeFalse

                $script:mockMethodGetCallCount | Should-Be 1
            }
        }
    }

    Context 'When the alert is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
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

Describe 'SqlAgentAlert\Set()' -Tag 'Set' {
    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:methodTestCallCount = 0
            $script:methodModifyCallCount = 0
        }
    }

    Context 'When it does not exist and Ensure is Present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    Severity     = 16
                } |
                    # Mock method Modify which is called by the case method Set().
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                        $script:methodModifyCallCount += 1
                    } -PassThru |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:methodTestCallCount += 1
                        return $false
                    } -PassThru
            }
        }

        It 'Should create alert' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = $mockInstance.Set()

                $script:methodModifyCallCount | Should-Be 1
                $script:methodTestCallCount | Should-Be 1
            }
        }

        It 'Should create alert with MessageId' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    MessageId    = 50001
                } |
                    # Mock method Modify which is called by the case method Set().
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                        $script:methodModifyCallCount += 1
                    } -PassThru |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:methodTestCallCount += 1
                        return $false
                    } -PassThru

                $null = $mockInstance.Set()

                $script:methodModifyCallCount | Should-Be 1
                $script:methodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When it exists and Ensure is Absent' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockInstance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Absent'
                } |
                    # Mock method Modify which is called by the case method Set().
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                        $script:methodModifyCallCount += 1
                    } -PassThru |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:methodTestCallCount += 1
                        return $false
                    } -PassThru
            }
        }

        It 'Should remove alert' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = $script:mockInstance.Set()

                $script:methodModifyCallCount | Should-Be 1
                $script:methodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the alert is <CurrentState> and Ensure is <DesiredState> with <Scenario>' -Tag 'Lifecycle' -ForEach $stateCases {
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

                    foreach ($propertyName in $Options.Keys)
                    {
                        $script:mockChanges[0].$propertyName | Should-Be $Options.$propertyName
                    }
                }
            }
        }
    }

    Context 'When the alert collection is unavailable' -Tag 'Lifecycle' {
        It 'Should stop Set before Modify' {
            InModuleScope -ScriptBlock {
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockServer.JobServer.Alerts = $null
                $mockResource = [SqlAgentAlert] @{
                    Name          = 'TestAlert'
                    InstanceName  = 'NamedInstance'
                    Ensure        = 'Present'
                    Severity      = 16
                }

                $mockResource.SqlServerObject = $mockServer
                $script:mockModifyCalls = 0
                $mockResource | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                    $script:mockModifyCalls += 1
                }

                $expectedMessage = $mockResource.localizedData.SqlAgentAlert_GettingCurrentState -f 'TestAlert', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Set() } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $script:mockModifyCalls | Should-Be 0
            }
        }
    }
}

Describe 'SqlAgentAlert\GetCurrentState()' -Tag 'GetCurrentState' {
    Context 'When the named SMO lookup throws an exception' {
        It 'Should report the failure without returning absent state' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAgentAlert] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = 'Absent'
                }
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockResource.SqlServerObject = $mockServer
                $mockAlertCollection = $mockServer.JobServer.Alerts
                $mockAlertCollection.MockNamedLookupException = [System.InvalidOperationException]::new('Alert indexer read failed')
                $expectedMessage = $mockResource.localizedData.SqlAgentAlert_GettingCurrentState -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState(@{ Name = 'Sales' }) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Alert indexer read failed*"
                $mockAlertCollection.MockNamedLookupCount | Should-Be 1
            }
        }
    }

    Context 'When the alert lookup reports a non-terminating read error' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAgentAlert -MockWith {
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                Write-Error -Message 'Alert read failed' -Category ReadError
            }
        }

        It 'Should report the failure without returning an alert state' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAgentAlert] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = 'Absent'
                }
                $mockResource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $expectedMessage = $mockResource.localizedData.SqlAgentAlert_GettingCurrentState -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.GetCurrentState(@{ Name = 'Sales' }) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Alert read failed*"
            }
        }
    }
}

Describe 'SqlAgentAlert\Modify()' -Tag 'Modify' {
    Context 'When the named SMO lookup throws an exception' {
        BeforeAll {
            Mock -CommandName New-SqlDscAgentAlert
            Mock -CommandName Set-SqlDscAgentAlert
            Mock -CommandName Remove-SqlDscAgentAlert
        }

        It 'Should report the read failure and skip alert changes' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlAgentAlert] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = 'Present'
                }
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $mockResource.SqlServerObject = $mockServer
                $mockAlertCollection = $mockServer.JobServer.Alerts
                $mockAlertCollection.MockNamedLookupException = [System.InvalidOperationException]::new('Alert indexer read failed')
                $expectedMessage = $mockResource.localizedData.SqlAgentAlert_GettingCurrentState -f 'Sales', 'NamedInstance'

                Set-StrictMode -Version 1.0
                $failure = { $mockResource.Modify(@{ Severity = 16 }) } | Should-Throw

                $failure.Exception.Message | Should-BeLikeString "*$expectedMessage*Alert indexer read failed*"
                $mockAlertCollection.MockNamedLookupCount | Should-Be 1
            }

            Should-NotInvoke -CommandName New-SqlDscAgentAlert
            Should-NotInvoke -CommandName Set-SqlDscAgentAlert
            Should-NotInvoke -CommandName Remove-SqlDscAgentAlert
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Get-SqlDscAgentAlert'
                Ensure     = 'Present'
            }
            @{
                Dependency = 'New-SqlDscAgentAlert'
                Ensure     = 'Present'
            }
            @{
                Dependency = 'Set-SqlDscAgentAlert'
                Ensure     = 'Present'
            }
            @{
                Dependency = 'Remove-SqlDscAgentAlert'
                Ensure     = 'Absent'
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -eq 'Set-SqlDscAgentAlert')
            {
                Mock -CommandName Get-SqlDscAgentAlert -MockWith {
                    $mockAlert = [Microsoft.SqlServer.Management.Smo.Agent.Alert]::new()
                    $mockAlert.Severity = 10
                    return $mockAlert
                }
            }
            elseif ($Dependency -eq 'New-SqlDscAgentAlert')
            {
                Mock -CommandName Get-SqlDscAgentAlert
            }

            $mockResource = InModuleScope -Parameters @{ Ensure = $Ensure } -ScriptBlock {
                $resource = [SqlAgentAlert] @{
                    Name         = 'Sales'
                    InstanceName = 'NamedInstance'
                    Ensure       = $Ensure
                }
                $resource.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                return $resource
            }
        }

        Context 'When the command throws an exception' {
            BeforeAll {
                Mock -CommandName $Dependency -MockWith {
                    throw 'Operation failed'
                }
            }

            It 'Should report the failed operation' {
                InModuleScope -Parameters @{ MockResource = $mockResource } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = { $MockResource.Modify(@{ Severity = 16 }) } |
                        Should-Throw -ExceptionMessage '*Operation failed*'
                }
            }
        }

        Context 'When the command reports a non-terminating error' {
            BeforeAll {
                Mock -CommandName $Dependency -MockWith {
                    $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                    Write-Error -Message 'Alert operation failed' -Category InvalidOperation
                }
            }

            It 'Should stop the operation and report the failure' {
                InModuleScope -Parameters @{ MockResource = $mockResource } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $failure = { $MockResource.Modify(@{ Severity = 16 }) } | Should-Throw

                    $failure.Exception.Message | Should-BeLikeString '*Alert operation failed*'
                }

                if ($Dependency -eq 'Get-SqlDscAgentAlert')
                {
                    Should-NotInvoke -CommandName New-SqlDscAgentAlert
                    Should-NotInvoke -CommandName Set-SqlDscAgentAlert
                    Should-NotInvoke -CommandName Remove-SqlDscAgentAlert
                }
            }
        }
    }

    BeforeAll {
        Mock -CommandName New-SqlDscAgentAlert
        Mock -CommandName Remove-SqlDscAgentAlert
        Mock -CommandName Set-SqlDscAgentAlert
    }


    Context 'When Ensure is Present and alert does not exist' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAgentAlert
        }

        It 'Should create alert with Severity' {
            InModuleScope -ScriptBlock {
                $instance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    Severity     = 16
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru

                $properties = @{
                    Severity = 16
                }

                $null = $instance.Modify($properties)
            }

            Should-Invoke -CommandName Get-SqlDscAgentAlert -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-SqlDscAgentAlert -Exactly -ParameterFilter {
                $Severity -eq 16
            } -Scope It -Times 1
            Should-Invoke -CommandName Set-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Remove-SqlDscAgentAlert -Exactly -Scope It -Times 0
        }

        It 'Should create alert with MessageId' {
            InModuleScope -ScriptBlock {
                $instance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    MessageId    = 50001
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru

                $properties = @{
                    MessageId = 50001
                }

                $null = $instance.Modify($properties)
            }

            Should-Invoke -CommandName Get-SqlDscAgentAlert -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-SqlDscAgentAlert -Exactly -ParameterFilter {
                $MessageId -eq 50001
            } -Scope It -Times 1
            Should-Invoke -CommandName Set-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Remove-SqlDscAgentAlert -Exactly -Scope It -Times 0
        }
    }

    Context 'When Ensure is Present and alert exists' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAgentAlert -MockWith {
                [PSCustomObject] @{
                    Name      = 'TestAlert'
                    Severity  = 10
                    MessageId = 0
                }
            }
        }

        It 'Should update alert when Severity property differs' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    Severity     = 16
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru

                $properties = @{
                    Severity = 16
                }

                $null = $instance.Modify($properties)
            }

            Should-Invoke -CommandName Get-SqlDscAgentAlert -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Set-SqlDscAgentAlert -Exactly -ParameterFilter {
                $AlertObject.Name -eq 'TestAlert' -and
                $Severity -eq 16
            } -Scope It -Times 1
            Should-Invoke -CommandName New-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Remove-SqlDscAgentAlert -Exactly -Scope It -Times 0
        }

        It 'Should update alert when MessageId property differs' {
            Mock -CommandName Get-SqlDscAgentAlert -MockWith {
                [PSCustomObject] @{
                    Name      = 'TestAlert'
                    Severity  = 0
                    MessageId = 50001
                }
            }

            InModuleScope -ScriptBlock {
                $instance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    MessageId    = 50002
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru

                $properties = @{
                    MessageId = 50002
                }

                $null = $instance.Modify($properties)
            }

            Should-Invoke -CommandName Get-SqlDscAgentAlert -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Set-SqlDscAgentAlert -Exactly -ParameterFilter {
                $AlertObject.Name -eq 'TestAlert' -and
                $MessageId -eq 50002
            } -Scope It -Times 1
            Should-Invoke -CommandName New-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Remove-SqlDscAgentAlert -Exactly -Scope It -Times 0
        }

        It 'Should not update alert when no properties differ' {
            Mock -CommandName Get-SqlDscAgentAlert -MockWith {
                [PSCustomObject] @{
                    Name      = 'TestAlert'
                    Severity  = 16
                    MessageId = 0
                }
            }

            InModuleScope -ScriptBlock {
                $instance = [SqlAgentAlert] @{
                    Name         = 'TestAlert'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    Severity     = 16
                } |
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetServerObject' -Value {
                        return [Microsoft.SqlServer.Management.Smo.Server]::new()
                    } -PassThru

                $properties = @{
                    Severity = 16
                }

                $null = $instance.Modify($properties)
            }

            Should-Invoke -CommandName Get-SqlDscAgentAlert -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Set-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName New-SqlDscAgentAlert -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Remove-SqlDscAgentAlert -Exactly -Scope It -Times 0
        }
    }
}

Describe 'SqlAgentAlert\AssertProperties()' -Tag 'AssertProperties' {
    Context 'When passing mutually exclusive parameters' {
        Context 'When passing both Severity and MessageId' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlAgentAlertInstance = [SqlAgentAlert]::new()
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name      = 'TestAlert'
                        Ensure    = 'Present'
                        Severity  = 16
                        MessageId = 50001
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw -ExceptionMessage '*may be used at the same time*'
                }
            }
        }
    }

    Context 'When passing valid parameter combinations' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlAgentAlertInstance = [SqlAgentAlert]::new()
            }
        }

        Context 'When Ensure is Present' {
            It 'Should throw when neither Severity nor MessageId are specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name   = 'TestAlert'
                        Ensure = 'Present'
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw -ExceptionMessage '*(DRC0052)*'
                }
            }

            It 'Should not throw when only Severity is specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name     = 'TestAlert'
                        Ensure   = 'Present'
                        Severity = 16
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }
            }

            It 'Should not throw when only MessageId is specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name      = 'TestAlert'
                        Ensure    = 'Present'
                        MessageId = 50001
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }
            }
        }

        Context 'When Ensure is Absent' {
            It 'Should not throw when only Name and Ensure are specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name   = 'TestAlert'
                        Ensure = 'Absent'
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }
            }
        }
    }

    Context 'When passing invalid parameter combinations' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlAgentAlertInstance = [SqlAgentAlert]::new()
            }
        }

        Context 'When Ensure is Absent and Severity or MessageId are specified' {
            It 'Should throw the correct error when Severity is specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name     = 'TestAlert'
                        Ensure   = 'Absent'
                        Severity = 16
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw -ExceptionMessage '*(DRC0053)*'
                }
            }

            It 'Should throw the correct error when MessageId is specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name      = 'TestAlert'
                        Ensure    = 'Absent'
                        MessageId = 50001
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw -ExceptionMessage '*(DRC0053)*'
                }
            }

            It 'Should throw the correct error when both Severity and MessageId are specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name      = 'TestAlert'
                        Ensure    = 'Absent'
                        Severity  = 16
                        MessageId = 50001
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw -ExceptionMessage '*(DRC0053)*'
                }
            }
        }
    }

    Context 'When validating Assert-BoundParameter calls' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlAgentAlertInstance = [SqlAgentAlert]::new()
            }
        }

        Context 'When Ensure is Present' {
            BeforeAll {
                Mock -CommandName 'Assert-BoundParameter'
            }

            It 'Should call Assert-BoundParameter to validate at least one of Severity or MessageId is specified' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name     = 'TestAlert'
                        Ensure   = 'Present'
                        Severity = 16
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }

                Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ParameterFilter {
                    $BoundParameterList -is [hashtable] -and
                    $AtLeastOneList -contains 'Severity' -and
                    $AtLeastOneList -contains 'MessageId' -and
                    $IfEqualParameterList.Ensure -eq 'Present'
                } -Scope It -Times 1
            }

            It 'Should call Assert-BoundParameter to validate Severity and MessageId are mutually exclusive' {
                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name     = 'TestAlert'
                        Ensure   = 'Present'
                        Severity = 16
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }

                Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ParameterFilter {
                    $BoundParameterList -is [hashtable] -and
                    $MutuallyExclusiveList1 -contains 'Severity' -and
                    $MutuallyExclusiveList2 -contains 'MessageId' -and
                    $IfEqualParameterList.Ensure -eq 'Present'
                } -Scope It -Times 1
            }
        }

        Context 'When Ensure is Absent' {
            It 'Should call Assert-BoundParameter to validate Severity and MessageId are not allowed' {
                Mock -CommandName 'Assert-BoundParameter'

                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name   = 'TestAlert'
                        Ensure = 'Absent'
                    }

                    $null = $script:mockSqlAgentAlertInstance.AssertProperties($properties)
                }

                Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ParameterFilter {
                    $BoundParameterList -is [hashtable] -and
                    $NotAllowedList -contains 'Severity' -and
                    $NotAllowedList -contains 'MessageId' -and
                    $IfEqualParameterList.Ensure -eq 'Absent'
                } -Scope It -Times 1
            }

            It 'Should call Assert-BoundParameter with correct parameters when Severity is specified' {
                Mock -CommandName 'Assert-BoundParameter' -MockWith {
                    # Simulate the Assert-BoundParameter throwing an exception for NotAllowed parameters
                    if ($NotAllowedList -and ($BoundParameterList.ContainsKey('Severity') -or $BoundParameterList.ContainsKey('MessageId')))
                    {
                        throw 'Parameter validation failed'
                    }
                }

                InModuleScope -ScriptBlock {
                    $properties = @{
                        Name     = 'TestAlert'
                        Ensure   = 'Absent'
                        Severity = 16
                    }

                    $null = { $script:mockSqlAgentAlertInstance.AssertProperties($properties) } | Should-Throw
                }

                Should-Invoke -CommandName 'Assert-BoundParameter' -Exactly -ParameterFilter {
                    $BoundParameterList -is [hashtable] -and
                    $NotAllowedList -contains 'Severity' -and
                    $NotAllowedList -contains 'MessageId' -and
                    $IfEqualParameterList.Ensure -eq 'Absent'
                } -Scope It -Times 1
            }
        }
    }
}
