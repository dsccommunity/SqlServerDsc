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

    Context 'When the diagnostic job detects a missing log terminator' {
        BeforeAll {
            Mock -CommandName Assert-ElevatedUser
            if (-not ('SqlStartupRegistryProbe' -as [System.Type]))
            {
                Add-Type -Path "$PSScriptRoot/../../TestHelpers/SqlStartupRegistryProbe.cs" -ErrorAction 'Stop'
            }

            $mockClass = InModuleScope -ScriptBlock { [StartupParameters] }
            $originalTrace = $env:SQLSERVERDSC_TRACE_STARTUP_REGISTRY
            $originalRepair = $env:SQLSERVERDSC_REPAIR_STARTUP_REGISTRY
            $originalBuild = $env:TF_BUILD
            $env:SQLSERVERDSC_TRACE_STARTUP_REGISTRY = '1'
            $env:TF_BUILD = 'True'
        }

        BeforeEach {
            $env:SQLSERVERDSC_REPAIR_STARTUP_REGISTRY = '1'
            $env:TF_BUILD = 'True'
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Name = 'MSSQL$DSCSQLTEST'
            $mockServiceObject.Type = 'SqlServer'
            $mockServiceObject.Parent = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
            $mockServiceObject.Parent.Name = [System.Environment]::MachineName
            $mockServiceObject.StartupParameters = '-dfile.mdf;-eERRORLOG;-lfile.ldf;-t8011'
            $mockRegistry = [PSCustomObject] @{
                Writes = 0
                Attempts = 0
                Repaired = $false
                FailWrite = $false
                FailRead = $false
                ReadAllCount = 0
                AfterValue = '-lfile.ldf'
            }
            $mockServiceObject.UserData = $mockRegistry
            $mockServiceObject | Add-Member -MemberType ScriptMethod -Name Alter -Value {
                $this.UserData.Writes++
            }

            $mockRegistry | Add-Member -MemberType ScriptMethod -Name Read -Value {
                param ($allArguments)

                if ($this.FailRead -and $this.Attempts)
                {
                    throw [System.IO.IOException]::new()
                }

                if ($allArguments)
                {
                    $this.ReadAllCount++
                    $other = [System.Text.Encoding]::Unicode.GetBytes('-eERRORLOG' + [System.Char] 0)
                    [SqlStartupRegistryProbe]::Inspect('SQLArg1', 1, $other, $other.Length)
                }

                $value = $this.AfterValue
                if ($this.Writes -eq 0 -or $this.Repaired)
                {
                    $value = '-lfile.ldf' + [System.Char] 0
                }

                $bytes = [System.Text.Encoding]::Unicode.GetBytes($value)
                [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $bytes, $bytes.Length)
            }

            $mockRegistry | Add-Member -MemberType ScriptMethod -Name TryRepair -Value {
                $this.Attempts++
                if ($this.FailWrite)
                {
                    throw [System.UnauthorizedAccessException]::new()
                }

                $this.Repaired = $true
                return $true
            }

            $mockClass::ReplayRegistry = $mockRegistry
            $mockClass::ReplayStopped = $false
            $mockClass::ReplayWrite = 0
        }

        AfterAll {
            $mockClass::ReplayRegistry = $null
            $mockClass::ReplayStopped = $false
            $mockClass::ReplayWrite = 0
            $env:SQLSERVERDSC_TRACE_STARTUP_REGISTRY = $originalTrace
            $env:SQLSERVERDSC_REPAIR_STARTUP_REGISTRY = $originalRepair
            $env:TF_BUILD = $originalBuild
        }

        It 'Should fail after a verified repair and prevent a teardown write' {
            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter bytes=20 terminated=False*AfterRepair repair=Written bytes=22 terminated=True matchesExpected=True verified=True*'

            $null = Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @(8011) -Force

            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.ReadAllCount | Should-Be 2
            $mockRegistry.Attempts | Should-Be 1
        }

        It 'Should report a failed write and read back the unchanged value' {
            $mockRegistry.FailWrite = $true

            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter*AfterRepair repair=UnauthorizedAccessException bytes=20 terminated=False*verified=False*'

            $mockRegistry.Attempts | Should-Be 1
        }

        It 'Should preserve the original failure if verification fails' {
            $mockRegistry.FailRead = $true

            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter*AfterRepair repair=Written readError=IOException verified=False*'
        }

        It 'Should leave the registry unchanged with repair disabled' {
            $env:SQLSERVERDSC_REPAIR_STARTUP_REGISTRY = '0'

            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter bytes=20 terminated=False*'

            $mockRegistry.Attempts | Should-Be 0
        }

        It 'Should skip repair outside Azure Pipelines' {
            $env:TF_BUILD = 'False'

            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter*repair=Skipped*'

            $mockRegistry.Attempts | Should-Be 0
        }

        It 'Should skip repair if the path also changed during Alter' {
            $mockRegistry.AfterValue = '-lFile.ldf'

            { Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force } |
                Should-Throw -ExceptionMessage '*AfterAlter*repair=Skipped*'

            $mockRegistry.Attempts | Should-Be 0
        }

        It 'Should bypass the local probe for a remote instance of the same name' {
            $mockServiceObject.Parent.Name = 'remote-' + [System.Environment]::MachineName

            $null = Set-SqlDscStartupParameter -ServiceObject $mockServiceObject -InternalTraceFlag @() -Force

            $mockRegistry.Writes | Should-Be 1
            $mockRegistry.ReadAllCount | Should-Be 0
            $mockRegistry.Attempts | Should-Be 0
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
