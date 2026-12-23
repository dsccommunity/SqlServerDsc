[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

class RemoveSqlDscLoginTestDbException : System.Data.Common.DbException
{
    [System.Int32] $Number

    RemoveSqlDscLoginTestDbException([System.String] $message, [System.Int32] $number) : base($message)
    {
        $this.Number = $number
    }
}

Describe 'Remove-SqlDscLogin' -Tag 'Public' {
    Context 'When the named login is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerWithObject, 'Sales')
            $mockObject | Add-Member -NotePropertyName MockWrites -NotePropertyValue 0
            $mockObject | Add-Member -MemberType ScriptMethod -Name Drop -Force -Value { $this.MockWrites++ }
            $mockServerWithObject.Logins.Add('Sales', $mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Login_Get_Missing }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Remove-SqlDscLogin -Name 'Sales' -Force -KillActiveSessions
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.MockWrites | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing login error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Remove-SqlDscLogin -Name 'Sales' -Force -KillActiveSessions -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDL0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.MockWrites | Should-Be 0
        }
    }

    BeforeDiscovery {
        $mockRemovalFailures = @(
            @{
                MockFailedOperation = 'EnumProcesses'
                MockFailureMessage  = 'Cannot list sessions'
                MockErrorNumber     = $null
                ExpectedKillCalls   = 0
                ExpectedDropCalls   = 0
            }
            @{
                MockFailedOperation = 'KillProcess'
                MockFailureMessage  = 'User does not have permission to use the KILL statement.'
                MockErrorNumber     = 6102
                ExpectedKillCalls   = 1
                ExpectedDropCalls   = 0
            }
            @{
                MockFailedOperation = 'KillProcess'
                MockFailureMessage  = 'Process ID 75 is not an active process ID.'
                MockErrorNumber     = $null
                ExpectedKillCalls   = 1
                ExpectedDropCalls   = 0
            }
            @{
                MockFailedOperation = 'Drop'
                MockFailureMessage  = 'Cannot drop login'
                MockErrorNumber     = $null
                ExpectedKillCalls   = 2
                ExpectedDropCalls   = 1
            }
        )
    }

    Context 'When one login fails with "<MockFailureMessage>"' -ForEach $mockRemovalFailures {
        BeforeAll {
            $mockDropMessage = InModuleScope -ScriptBlock { $script:localizedData.Login_Remove_Failed }
        }

        BeforeEach {
            $mockException = if ($null -ne $MockErrorNumber)
            {
                [RemoveSqlDscLoginTestDbException]::new($MockFailureMessage, $MockErrorNumber)
            }
            else
            {
                [System.InvalidOperationException]::new($MockFailureMessage)
            }

            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            Add-Member -InputObject $mockServerObject -NotePropertyMembers @{
                MockFailedOperation = $MockFailedOperation
                MockException       = $mockException
                MockKilledSessions  = [System.Collections.Generic.List[int]]::new()
            }
            Add-Member -InputObject $mockServerObject -MemberType ScriptMethod -Name EnumProcesses -Force -Value {
                if ($this.MockFailedOperation -eq 'EnumProcesses')
                {
                    throw $this.MockException
                }

                return @{ Rows = @(@{ Spid = 75 }, @{ Spid = 76 }) }
            }
            Add-Member -InputObject $mockServerObject -MemberType ScriptMethod -Name KillProcess -Force -Value {
                param ($processId)

                $this.MockKilledSessions.Add($processId)

                if ($this.MockFailedOperation -eq 'KillProcess')
                {
                    throw $this.MockException
                }
            }

            $mockFailingLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockServerObject, 'Operator')
            Add-Member -InputObject $mockFailingLogin -NotePropertyName MockDropCalls -NotePropertyValue 0
            Add-Member -InputObject $mockFailingLogin -MemberType ScriptMethod -Name Drop -Force -Value {
                $this.MockDropCalls += 1

                if ($this.Parent.MockFailedOperation -eq 'Drop')
                {
                    throw $this.Parent.MockException
                }
            }

            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockNextServer, 'OtherLogin')
            Add-Member -InputObject $mockNextLogin -NotePropertyName MockDropCalls -NotePropertyValue 0
            Add-Member -InputObject $mockNextLogin -MemberType ScriptMethod -Name Drop -Force -Value {
                $this.MockDropCalls += 1
            }

            $mockPipelineInput = @($mockFailingLogin, $mockNextLogin)
            $mockParameters = @{
                KillActiveSessions = $true
                Force              = $true
            }
        }

        It 'Should report the failure and remove the next login under default preferences' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { $mockPipelineInput | Remove-SqlDscLogin @mockParameters }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException() | Should-Be $mockException
            $mockServerObject.MockKilledSessions.Count | Should-Be $ExpectedKillCalls
            $mockFailingLogin.MockDropCalls | Should-Be $ExpectedDropCalls
            $mockNextLogin.MockDropCalls | Should-Be 1
            $result.Continued | Should-BeTrue

            if ($MockFailedOperation -eq 'Drop')
            {
                $result.Errors[0].FullyQualifiedErrorId | Should-Be 'RSDL0001,Remove-SqlDscLogin'
                $result.Errors[0].Exception.Message | Should-BeLikeString "*$($mockDropMessage -f $mockFailingLogin.Name)*"
            }
        }

        It 'Should report the failure to the caller and skip the next login with ErrorAction Stop' {
            $caughtError = $null
            $output = [System.Collections.Generic.List[object]]::new()
            $callerContinued = $false
            $ErrorActionPreference = 'Continue'
            $ConfirmPreference = 'High'

            try
            {
                $mockPipelineInput | Remove-SqlDscLogin @mockParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $output.Add($_) }
                $callerContinued = $true
            }
            catch [System.Management.Automation.MethodInvocationException], [System.InvalidOperationException]
            {
                $caughtError = $_
            }

            $caughtError.Exception.GetBaseException() | Should-Be $mockException
            $output.Count | Should-Be 0
            $mockServerObject.MockKilledSessions.Count | Should-Be $ExpectedKillCalls
            $mockFailingLogin.MockDropCalls | Should-Be $ExpectedDropCalls
            $mockNextLogin.MockDropCalls | Should-Be 0
            $callerContinued | Should-BeFalse
            $ErrorActionPreference | Should-Be 'Continue'
            $ConfirmPreference | Should-Be 'High'

            if ($MockFailedOperation -eq 'Drop')
            {
                $caughtError.FullyQualifiedErrorId | Should-Be 'RSDL0001,Remove-SqlDscLogin'
            }
        }
    }

    Context 'When the Logins collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer.Logins | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }
        }

        It 'Should stop before using stale metadata' {
            $null = { Remove-SqlDscLogin -ServerObject $mockServer -Name 'Sales' -Refresh -Force } |
                Should-Throw -ExceptionMessage '*Refresh failed*'
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-KillActiveSessions] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'LoginObject'
            MockExpectedParameters = '-LoginObject <Login> [-KillActiveSessions] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Remove-SqlDscLogin').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have the correct command metadata' {
        $command = Get-Command -Name 'Remove-SqlDscLogin'

        $cmdletBindingAttribute = $command.ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $cmdletBindingAttribute.SupportsShouldProcess | Should-BeTrue
        $cmdletBindingAttribute.ConfirmImpact | Should-Be 'High'
    }

    It 'Should have correct parameter attributes for parameter set <ParameterSetName>' -ForEach @(
        @{
            ParameterSetName = 'ServerObject'
            ExpectedParameterTests = @(
                @{ ParameterName = 'ServerObject'; IsMandatory = $true; ValueFromPipeline = $true }
                @{ ParameterName = 'Name'; IsMandatory = $true; ValueFromPipeline = $false }
                @{ ParameterName = 'Refresh'; IsMandatory = $false; ValueFromPipeline = $false; ShouldExist = $true }
            )
        }
        @{
            ParameterSetName = 'LoginObject'
            ExpectedParameterTests = @(
                @{ ParameterName = 'LoginObject'; IsMandatory = $true; ValueFromPipeline = $true }
                @{ ParameterName = 'Refresh'; IsMandatory = $false; ValueFromPipeline = $false; ShouldExist = $false }
            )
        }
    ) {
        $command = Get-Command -Name 'Remove-SqlDscLogin'

        # Helper function to get parameter attribute for a specific parameter set
        $getParameterAttribute = {
            param($ParameterName, $ParameterSetName)

            $parameter = $command.Parameters[$ParameterName]
            if ($null -eq $parameter) {
                return $null
            }

            $parameterAttribute = $parameter.Attributes |
                Where-Object -FilterScript {
                    $_ -is [System.Management.Automation.ParameterAttribute] -and
                    ($_.ParameterSetName -eq $ParameterSetName -or $_.ParameterSetName -eq '__AllParameterSets')
                } |
                Select-Object -First 1

            return $parameterAttribute
        }

        foreach ($parameterTest in $ExpectedParameterTests) {
            $parameterAttribute = & $getParameterAttribute -ParameterName $parameterTest.ParameterName -ParameterSetName $ParameterSetName

            if ($parameterTest.ContainsKey('ShouldExist') -and $parameterTest.ShouldExist -eq $false) {
                $parameterAttribute | Should-BeFalsy -Because "Parameter '$($parameterTest.ParameterName)' should not exist in parameter set '$ParameterSetName'"
            } else {
                $parameterAttribute | Should-BeTruthy -Because "Parameter '$($parameterTest.ParameterName)' should exist in parameter set '$ParameterSetName'"
                $parameterAttribute.Mandatory | Should-Be $parameterTest.IsMandatory -Because "Parameter '$($parameterTest.ParameterName)' mandatory setting should be $($parameterTest.IsMandatory) in parameter set '$ParameterSetName'"
                $parameterAttribute.ValueFromPipeline | Should-Be $parameterTest.ValueFromPipeline -Because "Parameter '$($parameterTest.ParameterName)' ValueFromPipeline setting should be $($parameterTest.ValueFromPipeline) in parameter set '$ParameterSetName'"
            }
        }
    }

    Context 'When removing a login by ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            Mock -CommandName Get-SqlDscLogin -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                    $mockServerObject,
                    'TestLogin'
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                        $script:mockMethodDropCallCount += 1
                    } -PassThru -Force
            }

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'TestLogin'
            }
        }

        BeforeEach {
            $script:mockMethodDropCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -Confirm:$false @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -Force @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -WhatIf @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | Remove-SqlDscLogin -Name 'TestLogin' -Force

                $mockMethodDropCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Refresh' {
            It 'Should call Get-SqlDscLogin with Refresh parameter' {
                $mockServerObject | Remove-SqlDscLogin -Name 'TestLogin' -Refresh -Force

                Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Refresh -eq $true
                }
            }
        }
    }

    Context 'When removing a login by LoginObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                $mockServerObject,
                'TestLogin'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                    $script:mockMethodDropCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                LoginObject = $mockLoginObject
            }
        }

        BeforeEach {
            $script:mockMethodDropCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -Confirm:$false @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -Force @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscLogin -WhatIf @mockDefaultParameters

                $mockMethodDropCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter LoginObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockLoginObject | Remove-SqlDscLogin -Force

                $mockMethodDropCallCount | Should-Be 1
            }
        }
    }

    Context 'When using parameter KillActiveSessions' {
        BeforeDiscovery {
            $mockSessionStates = @(
                @{
                    MockSessionState   = 'the login has no sessions'
                    MockSessionId      = $null
                    MockKillError      = $null
                    MockWhatIf         = $false
                    ExpectedOperations = 'EnumProcesses, Drop'
                }
                @{
                    MockSessionState   = 'the session can be terminated'
                    MockSessionId      = 75
                    MockKillError      = $null
                    MockWhatIf         = $false
                    ExpectedOperations = 'EnumProcesses, KillProcess 75, Drop'
                }
                @{
                    MockSessionState   = 'the session exits before termination'
                    MockSessionId      = 75
                    MockKillError      = [RemoveSqlDscLoginTestDbException]::new('The process is no longer active.', 6106)
                    MockWhatIf         = $false
                    ExpectedOperations = 'EnumProcesses, KillProcess 75, Drop'
                }
                @{
                    MockSessionState   = 'WhatIf is requested with an active session'
                    MockSessionId      = 75
                    MockKillError      = $null
                    MockWhatIf         = $true
                    ExpectedOperations = ''
                }
            )
        }

        Context 'When <MockSessionState>' -ForEach $mockSessionStates {
            BeforeAll {
                $mockSessionServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                Add-Member -InputObject $mockSessionServer -NotePropertyMembers @{
                    MockSessionId   = $MockSessionId
                    MockKillError   = $MockKillError
                    MockOperations = [System.Collections.Generic.List[string]]::new()
                }
                Add-Member -InputObject $mockSessionServer -MemberType ScriptMethod -Name EnumProcesses -Force -Value {
                    $this.MockOperations.Add('EnumProcesses')

                    if ($null -eq $this.MockSessionId)
                    {
                        return @{ Rows = @() }
                    }

                    return @{ Rows = @(@{ Spid = $this.MockSessionId }) }
                }
                Add-Member -InputObject $mockSessionServer -MemberType ScriptMethod -Name KillProcess -Force -Value {
                    param ($processId)

                    $this.MockOperations.Add("KillProcess $processId")

                    if ($null -ne $this.MockKillError)
                    {
                        throw $this.MockKillError
                    }
                }
                $mockLoginObject = [Microsoft.SqlServer.Management.Smo.Login]::new($mockSessionServer, 'Operator')
                Add-Member -InputObject $mockLoginObject -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.Parent.MockOperations.Add('Drop')
                }
            }

            It 'Should perform the expected session and drop operations without emitting output' {
                $output = @(Remove-SqlDscLogin -LoginObject $mockLoginObject -KillActiveSessions -Force -WhatIf:$MockWhatIf)

                $output.Count | Should-Be 0
                $mockSessionServer.MockOperations -join ', ' | Should-Be $ExpectedOperations
            }
        }

        Context 'When using ServerObject parameter set with KillActiveSessions' {
            BeforeEach {
                $script:mockMethodDropCallCount = 0
            }

            BeforeAll {
                $mockServerObjectWithProcesses = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObjectWithProcesses.InstanceName = 'TestInstance'

                Mock -CommandName Get-SqlDscLogin -MockWith {
                    return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @(
                        $mockServerObjectWithProcesses,
                        'TestLogin'
                    ) |
                        Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                            $script:mockMethodDropCallCount += 1
                        } -PassThru -Force
                }
            }

            It 'Should drop the login returned by the lookup' {
                Remove-SqlDscLogin -ServerObject $mockServerObjectWithProcesses -Name 'TestLogin' -KillActiveSessions -Force

                $script:mockMethodDropCallCount | Should-Be 1
            }

            It 'Should not drop the login with WhatIf' {
                Remove-SqlDscLogin -ServerObject $mockServerObjectWithProcesses -Name 'TestLogin' -KillActiveSessions -Force -WhatIf

                $script:mockMethodDropCallCount | Should-Be 0
            }
        }
    }
}
