[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    $env:SqlServerDscCI = $true

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'

    # Loading mocked classes
    Add-Type -Path (Join-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath '../Stubs') -ChildPath 'SMO.cs')

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')

    Remove-Item -Path 'env:SqlServerDscCI'
}

Describe 'Set-SqlDscStartupParameter' -Tag 'Public' {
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

            { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0004*'

            $mockRegistry.Repairs | Should-Be 0
            $mockRegistry.Disposed | Should-BeTrue
        }

        Context 'When the log path changes after the repair' {
            It 'Should report a different terminated path at final verification' {
                $mockRegistry.DropTerminator = $true
                $mockRegistry.ChangeAfterRepair = $true

                { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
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

            { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0004*'

            $mockRegistry.Repairs | Should-Be 1
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should report denied write access after the SMO update' {
            $mockRegistry.DropTerminator = $true
            $mockRegistry.DenyWrite = $true

            { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -FullyQualifiedErrorId 'SSDSP0004,Set-SqlDscStartupParameter'

            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.Repairs | Should-Be 1
            $mockRegistry.Disposed | Should-BeTrue
        }

        It 'Should stop before Alter if the stored value already lacks its terminator' {
            $mockRegistry.Terminated = $false

            { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
                Should-Throw -ExceptionMessage '*SSDSP0003*'

            $mockRegistry.Writes | Should-Be 0
            $mockRegistry.Repairs | Should-Be 0
        }

        It 'Should reject a stale service object before Alter' {
            $mockRegistry.Value = '-lC:\Other\mastlog.ldf'

            { Set-SqlDscStartupParameter -ServiceObject $mockService -TraceFlag 1222 -Force } |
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

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [-TraceFlag <uint[]>] [-InternalTraceFlag <uint[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [-TraceFlag <uint[]>] [-InternalTraceFlag <uint[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Set-SqlDscStartupParameter').ParameterSets |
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

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            { Set-SqlDscStartupParameter -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing a ServiceObject with wrong service type' {
        BeforeAll {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Type = 'SqlAgent'

            Mock -CommandName Assert-ElevatedUser
        }

        Context 'When passing the value Stop for parameter ErrorAction' {
            It 'Should throw the correct error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.TraceFlag_Set_WrongServiceType
                }

                $mockErrorMessage = $mockErrorMessage -f 'SqlServer', 'SqlAgent'

                { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag @() -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        Context 'When passing the value SilentlyContinue for parameter ErrorAction' {
            It 'Should still throw the correct terminating error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.TraceFlag_Get_WrongServiceType
                }

                $mockErrorMessage = $mockErrorMessage -f 'SqlServer', 'SqlAgent'

                { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -TraceFlag @() -ErrorAction 'SilentlyContinue' } |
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

                { Set-SqlDscStartupParameter -ServerName 'localhost' -TraceFlag @() -ErrorAction 'Stop' } | Should-Throw -ExceptionMessage $mockErrorMessage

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
