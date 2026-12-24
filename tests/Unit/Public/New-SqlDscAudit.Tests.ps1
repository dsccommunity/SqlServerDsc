[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscAudit' -Tag 'Public' {
    Context 'When constructing an audit fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscAudit
            Mock -CommandName New-Object -MockWith {
                throw 'Audit construction failed'
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            }
        }

        It 'Should propagate the failure' {
            $null = { New-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -LogType 'ApplicationLog' -Force } |
                Should-Throw -ExceptionMessage 'Audit construction failed'
        }
    }

    Context 'When SMO fails to create the audit' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Sales')
            Add-Member -InputObject $mockAudit -MemberType ScriptMethod -Name Create -Force -Value {
                throw 'Audit creation failed'
            }

            Mock -CommandName Get-SqlDscAudit
            Mock -CommandName New-Object -MockWith {
                return $mockAudit
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            }
        }

        It 'Should propagate the failure' {
            $null = { New-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -LogType 'ApplicationLog' -Force } |
                Should-Throw -ExceptionMessage '*Audit creation failed*'
        }
    }

    Context 'When Get-SqlDscAudit fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscAudit -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { New-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -LogType 'ApplicationLog' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly seven parameter sets' {
        (Get-Command -Name 'New-SqlDscAudit').ParameterSets.Count | Should-Be 7
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'Log'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -LogType <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'File'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSize'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSizeAndMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'Log'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -LogType <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'File'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSize'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSizeAndMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscAudit'
            MockParameterSetName   = 'FileWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Path <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'Log'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'File'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'FileWithSize'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'FileWithMaxFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'FileWithMaxRolloverFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'FileWithSizeAndMaxFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscAudit'
            MockParameterSetName           = 'FileWithSizeAndMaxRolloverFiles'
            MockExpectedPipelineParameters = @('ServerObject')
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

    It 'Should have ConfirmImpact set to Medium' {
        $mockCmdletBinding = (Get-Command -Name 'New-SqlDscAudit').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'New-SqlDscAudit'
            MockParameterName  = 'OnFailure'
            MockExpectedValues = @('Continue', 'FailOperation', 'Shutdown')
        }
        @{
            MockCommandName    = 'New-SqlDscAudit'
            MockParameterName  = 'LogType'
            MockExpectedValues = @('SecurityLog', 'ApplicationLog')
        }
        @{
            MockCommandName    = 'New-SqlDscAudit'
            MockParameterName  = 'MaximumFileSizeUnit'
            MockExpectedValues = @('Megabyte', 'Gigabyte', 'Terabyte')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'New-SqlDscAudit'
            MockParameterName = 'QueueDelay'
            MockMinimum       = 1000
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'New-SqlDscAudit'
            MockParameterName = 'MaximumFileSize'
            MockMinimum       = 2
            MockMaximum       = 2147483647
        }
        @{
            MockCommandName   = 'New-SqlDscAudit'
            MockParameterName = 'MaximumRolloverFiles'
            MockMinimum       = 0
            MockMaximum       = 2147483647
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'New-SqlDscAudit').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Audit')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When adding an application log audit using mandatory parameters' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                LogType = 'ApplicationLog'
                Name = 'Log1'
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Confirm:$false @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'ApplicationLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Force @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'ApplicationLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -WhatIf @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'ApplicationLog'

                $mockMethodCreateCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | New-SqlDscAudit -LogType 'ApplicationLog' -Name 'Log1' -Force

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'ApplicationLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }
    }

    Context 'When adding an security log audit using mandatory parameters' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                LogType = 'SecurityLog'
                Name = 'Log1'
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Confirm:$false @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'SecurityLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Force @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'SecurityLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -WhatIf @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'SecurityLog'

                $mockMethodCreateCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | New-SqlDscAudit -LogType 'SecurityLog' -Name 'Log1' -Force

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'SecurityLog'

                $mockMethodCreateCallCount | Should-Be 1
            }
        }
    }

    Context 'When adding an file audit using mandatory parameters' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Confirm:$false @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'File'
                $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -Force @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'File'
                $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)

                $mockMethodCreateCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -WhatIf @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'File'
                $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)

                $mockMethodCreateCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | New-SqlDscAudit -Path (Get-TemporaryFolder) -Name 'Log1' -Force

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'File'
                $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)

                $mockMethodCreateCallCount | Should-Be 1
            }
        }
    }

    Context 'When adding an file audit and passing an invalid path' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $false
            }
        }

        It 'Should throw the correct error' {
            $mockNewSqlDscAuditParameters = @{
                ServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                Path = Get-TemporaryFolder
                Name = 'Log1'
            }

            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Audit_PathParameterValueInvalid
            }

            $mockErrorMessage = "Cannot validate argument on parameter 'Path'. " + ($mockErrorMessage -f (Get-TemporaryFolder))

            $null = { New-SqlDscAudit @mockNewSqlDscAuditParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing file audit optional parameters MaximumFileSize and MaximumFileSizeUnit' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -MaximumFileSize 1000 -MaximumFileSizeUnit 'Megabyte' @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.MaximumFileSize | Should-Be 1000
            $mockCreateAuditObject.MaximumFileSizeUnit | Should-Be 'Mb'

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When passing file audit optional parameters MaximumFiles' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -MaximumFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.MaximumFiles | Should-Be 2

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When passing file audit optional parameters MaximumRolloverFiles' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -MaximumRolloverFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.MaximumRolloverFiles | Should-Be 2

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When passing audit optional parameter AuditGuid' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -AuditGuid 'b5962b93-a359-42ef-bf1e-193e8a5f6222' @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.Guid | Should-Be 'b5962b93-a359-42ef-bf1e-193e8a5f6222'

            $mockMethodCreateCallCount | Should-Be 1
        }

        Context 'When passing an invalid GUID' {
            It 'Should throw the correct error' {
                $mockErrorMessage = 'Cannot validate argument on parameter ''AuditGuid''. The argument "not a guid" does not match the "^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$" pattern.'

                # Escape bracket so that Should -Throw works.
                $mockErrorMessage = $mockErrorMessage -replace '\[', '`['

                $null = { New-SqlDscAudit -AuditGuid 'not a guid' @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When passing audit optional parameter OnFailure' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        Context 'When passing the value <MockOnFailureValue>' -ForEach @(
            @{
                MockOnFailureValue = 'Continue'
            }
            @{
                MockOnFailureValue = 'FailOperation'
            }
            @{
                MockOnFailureValue = 'ShutDown'
            }
        ) {
            It 'Should call the mocked method and have correct values in the object' {
                New-SqlDscAudit -OnFailure $MockOnFailureValue @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockCreateAuditObject.Name | Should-Be 'Log1'
                $mockCreateAuditObject.DestinationType | Should-Be 'File'
                $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
                $mockCreateAuditObject.OnFailure | Should-Be $MockOnFailureValue

                $mockMethodCreateCallCount | Should-Be 1
            }
        }
    }

    Context 'When passing audit optional parameter QueueDelay' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -QueueDelay 1000 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.QueueDelay | Should-Be 1000

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When passing audit optional parameter Filter' {
        BeforeAll {
            $script:mockCreateAuditObject = $null

            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $script:mockCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            New-SqlDscAudit -AuditFilter "([server_principal_name] like '%ADMINISTRATOR'" @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockCreateAuditObject.Name | Should-Be 'Log1'
            $mockCreateAuditObject.DestinationType | Should-Be 'File'
            $mockCreateAuditObject.FilePath | Should-Be (Get-TemporaryFolder)
            $mockCreateAuditObject.Filter | Should-Be "([server_principal_name] like '%ADMINISTRATOR'"

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When passing optional parameter PassThru' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            } -MockWith {
                $mockNewCreateAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $PesterBoundParameters.ArgumentList[0],
                    $PesterBoundParameters.ArgumentList[1]
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                        $script:mockMethodCreateCallCount += 1
                    } -PassThru -Force

                return $mockNewCreateAuditObject
            }

            Mock -CommandName Get-SqlDscAudit

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
                Path = Get-TemporaryFolder
                Force = $true
            }
        }

        BeforeEach {
            $script:mockMethodCreateCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            $newSqlDscAuditResult = New-SqlDscAudit -PassThru @mockDefaultParameters

            $newSqlDscAuditResult.Name | Should-Be 'Log1'
            $newSqlDscAuditResult.DestinationType | Should-Be 'File'
            $newSqlDscAuditResult.FilePath | Should-Be (Get-TemporaryFolder)

            $mockMethodCreateCallCount | Should-Be 1
        }
    }

    Context 'When the requested audit already exists' {
        BeforeDiscovery {
            $callerDatabaseNames = @(
                @{
                    CallerDatabaseName = $null
                    Scenario           = 'with an empty caller DatabaseName'
                }
                @{
                    CallerDatabaseName = 'UnrelatedDatabase'
                    Scenario           = 'with an unrelated caller DatabaseName'
                }
            )
        }

        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServerObject, 'Log1')

            Add-Member -InputObject $mockAudit -MemberType 'ScriptMethod' -Name 'Create' -Value {
                $this.UserData++
            }

            Mock -CommandName Get-SqlDscAudit -MockWith {
                return $mockAudit
            }

            Mock -CommandName New-Object -MockWith {
                return $mockAudit
            } -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            }

            $auditParameters = @{
                ServerObject = $mockServerObject
                Name         = 'Log1'
                LogType      = 'ApplicationLog'
                Force        = $true
                PassThru     = $true
            }

            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Audit_AlreadyPresent
            }
        }

        It 'Should report the audit name and skip creation <Scenario>' -ForEach $callerDatabaseNames {
            $databaseName = $CallerDatabaseName
            $mockAudit.UserData = 0
            $auditError = $null
            $auditOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                New-SqlDscAudit @auditParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $auditOutput.Add($_) }
            }
            catch
            {
                $auditError = $_
            }

            $auditError.FullyQualifiedErrorId | Should-Be 'NSDA0001,New-SqlDscAudit'
            $auditError.CategoryInfo.Category | Should-Be 'InvalidOperation'
            $auditError.TargetObject | Should-BeString -CaseSensitive 'Log1'
            $auditError.Exception.GetType() | Should-Be ([System.Exception])
            $auditError.Exception.Message | Should-BeString -CaseSensitive ($expectedMessage -f 'Log1')
            $auditOutput.Count | Should-Be 0

            Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerObject -eq $mockServerObject -and $Name -eq 'Log1'
            }
            Should-NotInvoke -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Audit'
            }
            $mockAudit.UserData | Should-Be 0
        }
    }
}
