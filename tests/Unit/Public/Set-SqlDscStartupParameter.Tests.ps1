[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscStartupParameter' -Tag 'Public' {
    Context 'When Assert-ElevatedUser fails' {
        BeforeAll {
            $mockElevationError = [System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new('Elevation required.'),
                'UserNotElevated',
                'InvalidOperation',
                'Command parameters'
            )

            Mock -CommandName Assert-ElevatedUser -MockWith {
                throw $mockElevationError
            }
            Mock -CommandName Get-SqlDscManagedComputerService
        }

        It 'Should let the caller catch the elevation error with ErrorAction Stop' {
            $caughtError = $null

            try
            {
                $null = Set-SqlDscStartupParameter -TraceFlag 222 -Force -ErrorAction 'Stop'
            }
            catch
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'UserNotElevated,Set-SqlDscStartupParameter'
            $caughtError.Exception | Should-Be $mockElevationError.Exception
            Should-NotInvoke -CommandName Get-SqlDscManagedComputerService
            Should-NotInvoke -CommandName Get-StartupLogRegistry
        }
    }

    Context 'When Get-SqlDscManagedComputerService fails' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscStartupParameter -TraceFlag 4199 -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    BeforeAll {
        Mock -CommandName Get-StartupLogRegistry
    }

    Context 'When checking the startup log argument around an SMO update' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-StartupLogRegistry -MockWith {
                return $ServiceObject.UserData
            }
        }

        BeforeEach {
            $mockRegistry = [PSCustomObject] @{
                Value = '-lC:\Data\mastlog.ldf'
                Terminated = $true
                DropTerminator = $false
                ChangePath = $false
                ChangeAfterRepair = $false
                RepairSucceeds = $true
                DenyWrite = $false
                Repairs = 0
                Reads = 0
                Writes = 0
                Disposed = $false
            }
            $mockRegistry | Add-Member -MemberType ScriptMethod -Name Read -Value {
                $this.Reads++
                return [PSCustomObject] @{
                    Value = $this.Value
                    Terminated = $this.Terminated
                }
            }

            $mockRegistry | Add-Member -MemberType ScriptMethod -Name RestoreTerminator -Value {
                $this.Repairs++
                if ($this.DenyWrite)
                {
                    throw [System.UnauthorizedAccessException]::new()
                }

                $this.Terminated = $this.RepairSucceeds -and $this.Value -ceq $args[0]
                if ($this.ChangeAfterRepair)
                {
                    $this.Value = '-lC:\Other\mastlog.ldf'
                }
            }

            $mockRegistry | Add-Member -MemberType ScriptMethod -Name Dispose -Value {
                $this.Disposed = $true
            }

            $mockService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockService.Name = 'MSSQL$TEST'
            $mockService.Type = 'SqlServer'
            $mockService.UserData = $mockRegistry
            $mockService.StartupParameters = '-dmaster.mdf;-eERRORLOG;' + $mockRegistry.Value + ';-t8011'
            $mockService | Add-Member -MemberType ScriptMethod -Name Alter -Value {
                $this.UserData.Writes++
                $this.UserData.Terminated = -not $this.UserData.DropTerminator
                if ($this.UserData.ChangePath)
                {
                    $this.UserData.Value = $this.UserData.Value.ToUpperInvariant()
                }
            }
        }

        It 'Should leave a terminated value alone' {
            $result = Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force

            $result | Should-BeNull
            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.Repairs | Should-Be 0
            $mockRegistry.Reads | Should-Be 2
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should repair a lost terminator once and verify the result' {
            $mockRegistry.DropTerminator = $true

            $result = $mockService | Set-SqlDscStartupParameter -InternalTraceFlag @() -Force

            $result | Should-BeNull
            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.Repairs | Should-Be 1
            $mockRegistry.Reads | Should-Be 3
            $mockRegistry.Terminated | Should-BeTrue
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should refuse to overwrite a different log argument' {
            $mockRegistry.DropTerminator = $true
            $mockRegistry.ChangePath = $true

            $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0004*'

            $mockRegistry.Repairs | Should-Be 0
            $mockRegistry.Disposed | Should-BeTrue
        }

        Context 'When the log path changes after the repair' {
            It 'Should report a different terminated path at final verification' {
                $mockRegistry.DropTerminator = $true
                $mockRegistry.ChangeAfterRepair = $true

                $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                    Should-Throw -FullyQualifiedErrorId 'SSDSP0004,Set-SqlDscStartupParameter'

                $mockRegistry.Terminated | Should-BeTrue
                $mockRegistry.Reads | Should-Be 3
                $mockRegistry.Repairs | Should-Be 1
                $mockRegistry.Disposed | Should-BeTrue
            }
        }

        It 'Should report a failed repair without retrying' {
            $mockRegistry.DropTerminator = $true
            $mockRegistry.RepairSucceeds = $false

            $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0004*'

            $mockRegistry.Repairs | Should-Be 1
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should report denied write access after the SMO update' {
            $mockRegistry.DropTerminator = $true
            $mockRegistry.DenyWrite = $true

            $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -FullyQualifiedErrorId 'SSDSP0004,Set-SqlDscStartupParameter'

            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.Repairs | Should-Be 1
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should stop before Alter if the stored value already lacks its terminator' {
            $mockRegistry.Terminated = $false

            $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0003*'

            $mockRegistry.Writes | Should-Be 0
            $mockRegistry.Repairs | Should-Be 0
        }

        It 'Should reject a stale service object before Alter' {
            $mockRegistry.Value = '-lC:\Other\mastlog.ldf'

            $null = { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0003*'

            $mockRegistry.Writes | Should-Be 0
            $mockRegistry.Repairs | Should-Be 0
        }

        It 'Should skip registry access with WhatIf' {
            $null = Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -WhatIf

            Should-Invoke -CommandName Get-StartupLogRegistry -Exactly -Times 0 -Scope It
            $mockRegistry.Writes | Should-Be 0
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Set-SqlDscStartupParameter').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [-TraceFlag <uint[]>] [-InternalTraceFlag <uint[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [-TraceFlag <uint[]>] [-InternalTraceFlag <uint[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [-TraceFlag <uint32[]>] [-InternalTraceFlag <uint32[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [-TraceFlag <uint32[]>] [-InternalTraceFlag <uint32[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

    It 'Should use ByServerName as the default parameter set' {
        (Get-Command -Name 'Set-SqlDscStartupParameter').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Set-SqlDscStartupParameter'
            MockParameterSetName           = 'ByServiceObject'
            MockExpectedPipelineParameters = @('ServiceObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscStartupParameter'
            MockParameterSetName           = 'ByServerName'
            MockExpectedPipelineParameters = @()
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscStartupParameter').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            $null = { Set-SqlDscStartupParameter -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing a ServiceObject with wrong service type' {
        BeforeAll {
            $mockStartupParameters = '-T111'
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.ManagedServiceType_Assert_WrongServiceType -f 'DatabaseEngine', 'SqlServerAgent'
            }

            Mock -CommandName Assert-ElevatedUser
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'SQLSERVERAGENT'
            $mockServiceObject.Type = 'SqlAgent'
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.UserData = @{
                AlterCalls = 0
            }
            $mockServiceObject | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                $this.UserData.AlterCalls++
            }
        }

        It 'Should let the caller catch the service type error with ErrorAction Stop' {
            $caughtError = $null
            $setStartupParameters = @{
                ServiceObject = $mockServiceObject
                TraceFlag     = 222
                Force         = $true
                ErrorAction   = 'Stop'
            }

            try
            {
                $null = Set-SqlDscStartupParameter @setStartupParameters
            }
            catch
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'AMST0001,Set-SqlDscStartupParameter'
            $caughtError.Exception.Message | Should-Be $mockErrorMessage
            $caughtError.CategoryInfo.Category | Should-Be 'InvalidOperation'
            $caughtError.TargetObject | Should-Be $mockServiceObject
            Should-NotInvoke -CommandName Get-StartupLogRegistry
            $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive $mockStartupParameters
            $mockServiceObject.UserData.AlterCalls | Should-Be 0
        }

        Context 'When passing the value SilentlyContinue for parameter ErrorAction' {
            It 'Should still throw the correct terminating error' {
                $null = { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag @() -ErrorAction 'SilentlyContinue' } |
                    Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }
    }

    Context 'When passing server name but an Managed Computer Service object is not returned' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser

            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $null
            }
        }

        Context 'When passing SilentlyContinue to ErrorAction' {
            It 'Should not throw ' {
                $null = Set-SqlDscStartupParameter -ServerName 'localhost' -TraceFlag @() -ErrorAction 'SilentlyContinue'

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing Stop to ErrorAction' {
            It 'Should return an empty array' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.TraceFlag_Set_FailedToFindServiceObject
                }

                $null = { Set-SqlDscStartupParameter -ServerName 'localhost' -TraceFlag @() -ErrorAction 'Stop' } | Should-Throw -ExceptionMessage $mockErrorMessage

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When setting a trace flag by a service object' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'

            Mock -CommandName Assert-ElevatedUser
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$SQL2022'
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            $mockServiceObject |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockMethodAlterCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag 4199 -Confirm:$false

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-T4199')

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag 4199 -Force

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-T4199')

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should not call the mocked method and should not have changed the value in the object' {
                $null = Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag 4199 -WhatIf

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive $mockStartupParameters

                $mockMethodAlterCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = $mockServiceObject | Set-SqlDscStartupParameter -TraceFlag 4199 -Force

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-T4199')

                $mockMethodAlterCallCount | Should-Be 1
            }
        }
    }

    Context 'When setting a trace flag by default parameter set and parameters default values' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $mockServiceObject
            }
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            $mockServiceObject |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockMethodAlterCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscStartupParameter -TraceFlag 4199 -Confirm:$false

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-T4199')

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct value in the object' {
                $null = Set-SqlDscStartupParameter -TraceFlag 4199 -Force

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-T4199')

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should not call the mocked method and should not have changed the value in the object' {
                $null = Set-SqlDscStartupParameter -TraceFlag 4199 -WhatIf

                # This is the object created by the mock and modified by the command.
                $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive $mockStartupParameters

                $mockMethodAlterCallCount | Should-Be 0
            }
        }
    }

    Context 'When clearing all trace flags' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199;-T3226'
            $mockExpectedStartupParameters = $mockStartupParameters -replace ';-T4199;-T3226'

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $mockServiceObject
            }
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            $mockServiceObject |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Set-SqlDscStartupParameter -TraceFlag @() -Force

            # This is the object created by the mock and modified by the command.
            $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive $mockExpectedStartupParameters

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When setting a internal trace flag by default parameter set and parameters default values' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $mockServiceObject
            }
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            $mockServiceObject |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct value in the object' {
            $null = Set-SqlDscStartupParameter -InternalTraceFlag 8688 -Confirm:$false

            # This is the object created by the mock and modified by the command.
            $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive ($mockStartupParameters + ';-t8688')

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When clearing all internal trace flags' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-t8688;-T3226'
            $mockExpectedStartupParameters = $mockStartupParameters -replace ';-t8688'

            Mock -CommandName Assert-ElevatedUser
            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $mockServiceObject
            }
        }

        BeforeEach {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            $mockServiceObject |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct value in the object, removed all internal trace flag ang kept normal trace flags' {
            $null = Set-SqlDscStartupParameter -InternalTraceFlag @() -Force

            # This is the object created by the mock and modified by the command.
            $mockServiceObject.StartupParameters | Should-BeString -CaseSensitive $mockExpectedStartupParameters

            $mockMethodAlterCallCount | Should-Be 1
        }
    }
}
