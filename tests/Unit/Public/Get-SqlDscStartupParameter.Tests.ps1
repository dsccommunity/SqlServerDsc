[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscStartupParameter' -Tag 'Public' {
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
                $null = Get-SqlDscStartupParameter -InstanceName 'Named' -ErrorAction 'Stop'
            }
            catch
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'UserNotElevated,Get-SqlDscStartupParameter'
            $caughtError.Exception | Should-Be $mockElevationError.Exception
            Should-NotInvoke -CommandName Get-SqlDscManagedComputerService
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
            $null = { Get-SqlDscStartupParameter -InstanceName 'Named' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Get-SqlDscStartupParameter').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServiceObject'
            MockExpectedParameters = '-ServiceObject <Service> [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Get-SqlDscStartupParameter'
            MockParameterSetName   = 'ByServerName'
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [<CommonParameters>]'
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
        (Get-Command -Name 'Get-SqlDscStartupParameter').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Get-SqlDscStartupParameter'
            MockParameterSetName           = 'ByServiceObject'
            MockExpectedPipelineParameters = @('ServiceObject')
        }
        @{
            MockCommandName                = 'Get-SqlDscStartupParameter'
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscStartupParameter').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('StartupParameters') -IgnoreOrder
    }

    Context 'When passing $null as ServiceObject' {
        It 'Should throw the correct error' {
            $mockErrorMessage = 'Cannot bind argument to parameter ''ServiceObject'' because it is null.'

            $null = { Get-SqlDscStartupParameter -ServiceObject $null } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing a ServiceObject with wrong service type' {
        BeforeAll {
            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.Type = 'SqlAgent'
            $mockServiceObject.StartupParameters = '-T111'

            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.ManagedServiceType_Assert_WrongServiceType -f 'DatabaseEngine', 'SqlServerAgent'
            }

            Mock -CommandName Assert-ElevatedUser
        }

        It 'Should let the caller catch the service type error with ErrorAction Stop' {
            $caughtError = $null

            try
            {
                $null = Get-SqlDscStartupParameter -ServiceObject $mockServiceObject -ErrorAction 'Stop'
            }
            catch
            {
                $caughtError = $_
            }

            $caughtError.FullyQualifiedErrorId | Should-Be 'AMST0001,Get-SqlDscStartupParameter'
            $caughtError.Exception.Message | Should-Be $mockErrorMessage
            $caughtError.CategoryInfo.Category | Should-Be 'InvalidOperation'
            $caughtError.TargetObject | Should-Be $mockServiceObject
        }

        Context 'When passing the value SilentlyContinue for parameter ErrorAction' {
            It 'Should still throw the correct terminating error' {
                $null = { Get-SqlDscStartupParameter -ServiceObject $mockServiceObject -ErrorAction 'SilentlyContinue' } |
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
            It 'Should not throw and return an empty array' {
                $result = Get-SqlDscStartupParameter -ServerName 'localhost' -ErrorAction 'SilentlyContinue'

                $result | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing Stop to ErrorAction' {
            It 'Should throw the correct error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.TraceFlag_Get_FailedToFindServiceObject
                }

                $null = { Get-SqlDscStartupParameter -ServerName 'localhost' -ErrorAction 'Stop' } | Should-Throw -ExceptionMessage $mockErrorMessage

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When only default startup parameters exist' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            Mock -CommandName Assert-ElevatedUser

            Mock -CommandName Get-SqlDscManagedComputerService -MockWith {
                return $mockServiceObject
            }
        }

        Context 'When passing no parameters' {
            It 'Should return an empty array' {
                $result = Get-SqlDscStartupParameter

                Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

                Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
                Should-HaveType 'System.String[]' -Actual $result.DataFilePath
                Should-HaveType 'System.String[]' -Actual $result.LogFilePath
                Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

                $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                $result.TraceFlag | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 1
            }
        }

        Context 'When passing specific server name' {
            It 'Should return an empty array' {
                $result = Get-SqlDscStartupParameter -ServerName 'localhost'

                Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

                Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
                Should-HaveType 'System.String[]' -Actual $result.DataFilePath
                Should-HaveType 'System.String[]' -Actual $result.LogFilePath
                Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

                $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                $result.TraceFlag | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -ParameterFilter {
                    $ServerName -eq 'localhost'
                } -Scope It -Times 1
            }
        }

        Context 'When passing specific instance name' {
            It 'Should return an empty array' {
                $result = Get-SqlDscStartupParameter -InstanceName 'SQL2022'

                Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

                Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
                Should-HaveType 'System.String[]' -Actual $result.DataFilePath
                Should-HaveType 'System.String[]' -Actual $result.LogFilePath
                Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

                $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                $result.TraceFlag | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -ParameterFilter {
                    $InstanceName -eq 'SQL2022'
                } -Scope It -Times 1
            }
        }

        Context 'When passing a service object' {
            It 'Should return an empty array' {
                $result = Get-SqlDscStartupParameter -ServiceObject $mockServiceObject

                Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

                Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
                Should-HaveType 'System.String[]' -Actual $result.DataFilePath
                Should-HaveType 'System.String[]' -Actual $result.LogFilePath
                Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

                $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                $result.TraceFlag | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 0
            }
        }

        Context 'When passing a service object via pipeline' {
            It 'Should accept ServiceObject from pipeline and return correct results' {
                $result = $mockServiceObject | Get-SqlDscStartupParameter

                Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

                Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
                Should-HaveType 'System.String[]' -Actual $result.DataFilePath
                Should-HaveType 'System.String[]' -Actual $result.LogFilePath
                Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

                $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                $result.TraceFlag | Should-BeFalsy

                Should-Invoke -CommandName Get-SqlDscManagedComputerService -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When one trace flag exist' {
        BeforeAll {
            $mockStartupParameters = '-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199'

            $mockServiceObject = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
            $mockServiceObject.StartupParameters = $mockStartupParameters
            $mockServiceObject.Type = 'SqlServer'

            Mock -CommandName Assert-ElevatedUser
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscStartupParameter -ServiceObject $mockServiceObject

            Should-HaveType (InModuleScope -ScriptBlock { [StartupParameters] }) -Actual $result

            Should-HaveType 'System.UInt32[]' -Actual $result.TraceFlag
            Should-HaveType 'System.String[]' -Actual $result.DataFilePath
            Should-HaveType 'System.String[]' -Actual $result.LogFilePath
            Should-HaveType 'System.String[]' -Actual $result.ErrorLogPath

            $result.DataFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
            $result.LogFilePath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
            $result.ErrorLogPath | Should-Be 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
            $result.TraceFlag | Should-BeCollection -Count 1
            $result.TraceFlag | Should-ContainCollection 4199
        }
    }
}
