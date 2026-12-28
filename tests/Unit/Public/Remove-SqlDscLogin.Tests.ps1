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
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockFirstServer, 'Sales')
            $mockThirdLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockThirdServer, 'Sales')

            foreach ($mockLogin in @($mockFirstLogin, $mockThirdLogin))
            {
                Add-Member -InputObject $mockLogin -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockLogin -MemberType ScriptMethod -Name Drop -Force -Value {
                    $this.MockWrites++
                }
            }

            Mock -CommandName Get-SqlDscLogin -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstLogin
                }

                return $mockThirdLogin
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Remove-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Times 3 -Scope It
            $mockFirstLogin.MockWrites | Should-Be 1
            $mockThirdLogin.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $null = {
                $mockServers | Remove-SqlDscLogin -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            Should-Invoke -CommandName Get-SqlDscLogin -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscLogin -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstLogin.MockWrites | Should-Be 1
            $mockThirdLogin.MockWrites | Should-Be 0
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

            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockFirstLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockFirstServer, 'FirstLogin')
            Add-Member -InputObject $mockFirstLogin -NotePropertyName MockDropCalls -NotePropertyValue 0
            Add-Member -InputObject $mockFirstLogin -MemberType ScriptMethod -Name Drop -Force -Value {
                $this.MockDropCalls += 1
            }

            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($mockNextServer, 'OtherLogin')
            Add-Member -InputObject $mockNextLogin -NotePropertyName MockDropCalls -NotePropertyValue 0
            Add-Member -InputObject $mockNextLogin -MemberType ScriptMethod -Name Drop -Force -Value {
                $this.MockDropCalls += 1
            }

            $mockPipelineInput = @($mockFirstLogin, $mockFailingLogin, $mockNextLogin)
            $mockParameters = @{
                KillActiveSessions = $true
                Force              = $true
            }
        }

        It 'Should report the failure and remove the next login' {
            $mockResult = @($mockPipelineInput | Remove-SqlDscLogin @mockParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException() | Should-Be $mockException
            $mockServerObject.MockKilledSessions.Count | Should-Be $ExpectedKillCalls
            $mockFirstLogin.MockDropCalls | Should-Be 1
            $mockFailingLogin.MockDropCalls | Should-Be $ExpectedDropCalls
            $mockNextLogin.MockDropCalls | Should-Be 1

            if ($MockFailedOperation -eq 'Drop')
            {
                $mockResult[0].FullyQualifiedErrorId | Should-Be 'RSDL0001,Remove-SqlDscLogin'
                $mockResult[0].Exception.Message | Should-BeLikeString "*$($mockDropMessage -f $mockFailingLogin.Name)*"
            }
        }

        It 'Should report the failure to the caller and skip the next login with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()
            $ErrorActionPreference = 'Continue'
            $ConfirmPreference = 'High'

            $mockError = {
                $mockPipelineInput | Remove-SqlDscLogin @mockParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw

            $mockExpectedType = if ($MockFailedOperation -eq 'Drop')
            {
                [System.InvalidOperationException]
            }
            else
            {
                [System.Management.Automation.MethodInvocationException]
            }

            $mockError.Exception | Should-HaveType $mockExpectedType
            $mockError.Exception.GetBaseException() | Should-Be $mockException
            $mockOutput.Count | Should-Be 0
            $mockServerObject.MockKilledSessions.Count | Should-Be $ExpectedKillCalls
            $mockFirstLogin.MockDropCalls | Should-Be 1
            $mockFailingLogin.MockDropCalls | Should-Be $ExpectedDropCalls
            $mockNextLogin.MockDropCalls | Should-Be 0
            $ErrorActionPreference | Should-Be 'Continue'
            $ConfirmPreference | Should-Be 'High'

            if ($MockFailedOperation -eq 'Drop')
            {
                $mockError.FullyQualifiedErrorId | Should-Be 'RSDL0001,Remove-SqlDscLogin'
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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Refresh failed*'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Remove-SqlDscLogin').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Remove-SqlDscLogin'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-KillActiveSessions] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Remove-SqlDscLogin'
            MockParameterSetName   = 'LoginObject'
            MockExpectedParameters = '-LoginObject <Login> [-KillActiveSessions] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Remove-SqlDscLogin'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Remove-SqlDscLogin'
            MockParameterSetName           = 'LoginObject'
            MockExpectedPipelineParameters = @('LoginObject')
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

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscLogin').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.SupportsShouldProcess | Should-BeTrue
        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Remove-SqlDscLogin').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Void') -IgnoreOrder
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
