[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscAudit' -Tag 'Public' {
    Context 'When refreshing the audit fails' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Sales')
            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Billing')
            $mockThirdAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Inventory')
            $mockAudits = @($mockFirstAudit, $mockAudit, $mockThirdAudit)

            foreach ($mockItem in $mockAudits)
            {
                $mockItem.UserData = 0
                $mockItem | Add-Member -MemberType ScriptMethod -Name Alter -Force -Value { $this.UserData++ }
                $mockItem | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value { return }
            }

            Add-Member -InputObject $mockAudit -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }
        }

        It 'Should alter only the first and third audits with ErrorAction Continue' {
            $mockResult = @($mockAudits | Set-SqlDscAudit -QueueDelay 2000 -Refresh -Force -PassThru -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeSame $mockThirdAudit
            $mockAudit.QueueDelay | Should-BeNull
            $mockFirstAudit.UserData | Should-Be 1
            $mockAudit.UserData | Should-Be 0
            $mockThirdAudit.UserData | Should-Be 1
        }

        It 'Should skip the third audit with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockAudits | Set-SqlDscAudit -QueueDelay 2000 -Refresh -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockAudit.QueueDelay | Should-BeNull
            $mockFirstAudit.UserData | Should-Be 1
            $mockAudit.UserData | Should-Be 0
            $mockThirdAudit.UserData | Should-Be 0
        }
    }

    BeforeDiscovery {
        $alterCases = @(
            @{
                Change      = 'queue delay'
                Current     = @{}
                Desired     = @{ QueueDelay = 2000 }
            }
            @{
                Change      = 'maximum files'
                Current     = @{ MaximumRolloverFiles = 5 }
                Desired     = @{ MaximumFiles = 10 }
            }
            @{
                Change      = 'maximum rollover files'
                Current     = @{ MaximumFiles = 10 }
                Desired     = @{ MaximumRolloverFiles = 5 }
            }
        )
    }

    Context 'When changing <Change> fails' -ForEach $alterCases {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Billing')
            $mockFirstAudit.UserData = 0
            $mockFirstAudit | Add-Member -MemberType ScriptMethod -Name Alter -Force -Value {
                $this.UserData += 1
            }

            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Sales')
            $mockNextAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Inventory')
            $mockAudit.UserData = 0
            $mockNextAudit.UserData = 0

            foreach ($property in $Current.Keys)
            {
                $mockAudit.$property = $Current[$property]
            }

            $mockAudit | Add-Member -MemberType ScriptMethod -Name Alter -Force -Value {
                $this.UserData += 1
                throw [System.InvalidOperationException]::new('Audit update failed')
            }
            $mockNextAudit | Add-Member -MemberType ScriptMethod -Name Alter -Force -Value {
                $this.UserData += 1
            }
        }

        It 'Should return the first and third audits with ErrorAction Continue' {
            $mockResult = @(
                @($mockFirstAudit, $mockAudit, $mockNextAudit) |
                    Set-SqlDscAudit @Desired -Force -PassThru -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Audit update failed'
            $mockResult[2] | Should-BeSame $mockNextAudit
            $mockFirstAudit.UserData | Should-Be 1
            $mockAudit.UserData | Should-Be 1
            $mockNextAudit.UserData | Should-Be 1
        }

        It 'Should skip the third audit with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                @($mockFirstAudit, $mockAudit, $mockNextAudit) |
                    Set-SqlDscAudit @Desired -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Audit update failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockFirstAudit.UserData | Should-Be 1
            $mockAudit.UserData | Should-Be 1
            $mockNextAudit.UserData | Should-Be 0
        }
    }

    Context 'When an SMO property assignment fails' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Sales')
            $mockAudit.UserData = 0
            $mockAudit | Add-Member -MemberType ScriptMethod -Name Alter -Value { $this.UserData += 1 }
        }

        It 'Should report the failed assignment without altering or returning the audit' {
            $mockResult = @(Set-SqlDscAudit -AuditObject $mockAudit -MaximumFiles ([System.UInt32]::MaxValue) -Force -PassThru -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception | Should-HaveType ([System.Management.Automation.SetValueInvocationException])
            $mockAudit.UserData | Should-Be 0
        }

        It 'Should propagate the property assignment error with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Set-SqlDscAudit -AuditObject $mockAudit -MaximumFiles ([System.UInt32]::MaxValue) -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.SetValueInvocationException])

            $mockOutput.Count | Should-Be 0
            $mockAudit.UserData | Should-Be 0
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
            $null = { Set-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -QueueDelay 1000 -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the named audit is missing on the second server' {
        BeforeAll {
            $mockServerWithoutAudit = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServerWithoutAudit | Add-Member -NotePropertyName Audits -NotePropertyValue @{}
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockFirstServer, 'Sales')
            $mockFirstServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockFirstAudit }
            $mockFirstAudit | Add-Member -MemberType ScriptMethod -Name Alter -Value { $this.UserData++ }
            $mockServerWithAudit = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServerWithAudit, 'Sales')
            $mockServerWithAudit | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockAudit }
            $mockAudit | Add-Member -MemberType ScriptMethod -Name Alter -Value { $this.UserData++ }
            $mockExpectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Audit_Missing }) -f 'Sales'

            Mock -CommandName New-SqlDscAudit
        }

        BeforeEach {
            $mockFirstAudit.UserData = 0
            $mockFirstAudit.QueueDelay = 1000
            $mockAudit.UserData = 0
            $mockAudit.QueueDelay = 1000
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @(
                @($mockFirstServer, $mockServerWithoutAudit, $mockServerWithAudit) |
                    Set-SqlDscAudit -Name 'Sales' -QueueDelay 2000 -Force -PassThru -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            ($mockResult[1].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDA0001'
            $mockResult[1].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $mockResult[1].Exception.Message | Should-Be $mockExpectedMessage
            $mockResult[1].TargetObject | Should-Be 'Sales'
            $mockResult[2] | Should-BeSame $mockAudit
            $mockFirstAudit.UserData | Should-Be 1
            $mockFirstAudit.QueueDelay | Should-Be 2000
            $mockAudit.UserData | Should-Be 1
            $mockAudit.QueueDelay | Should-Be 2000
            Should-NotInvoke -CommandName New-SqlDscAudit
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                @($mockFirstServer, $mockServerWithoutAudit, $mockServerWithAudit) |
                    Set-SqlDscAudit -Name 'Sales' -QueueDelay 2000 -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            ($mockError.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDA0001'
            $mockError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $mockError.Exception.Message | Should-Be $mockExpectedMessage
            $mockError.TargetObject | Should-Be 'Sales'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstAudit
            $mockFirstAudit.UserData | Should-Be 1
            $mockFirstAudit.QueueDelay | Should-Be 2000
            $mockAudit.UserData | Should-Be 0
            $mockAudit.QueueDelay | Should-Be 1000
            Should-NotInvoke -CommandName New-SqlDscAudit
        }
    }

    It 'Should have exactly twelve parameter sets' {
        (Get-Command -Name 'Set-SqlDscAudit').ParameterSets.Count | Should-Be 12
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSize'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSizeAndMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObject'
            MockExpectedParameters = '-AuditObject <Audit> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSize'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithMaxFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithMaxRolloverFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSizeAndMaxFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSize'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSizeAndMaxFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'ServerObjectWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObject'
            MockExpectedParameters = '-AuditObject <Audit> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSize'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithMaxFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithMaxRolloverFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSizeAndMaxFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-ReserveDiskSpace] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Set-SqlDscAudit'
            MockParameterSetName   = 'AuditObjectWithSizeAndMaxRolloverFiles'
            MockExpectedParameters = '-AuditObject <Audit> -MaximumFileSize <uint32> -MaximumFileSizeUnit <string> -MaximumRolloverFiles <uint32> [-AuditFilter <string>] [-OnFailure <string>] [-QueueDelay <uint32>] [-AuditGuid <string>] [-AllowAuditGuidChange] [-Force] [-Refresh] [-PassThru] [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObjectWithSize'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObjectWithMaxFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObjectWithMaxRolloverFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObjectWithSizeAndMaxFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'ServerObjectWithSizeAndMaxRolloverFiles'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObject'
            MockExpectedPipelineParameters = @('AuditObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObjectWithSize'
            MockExpectedPipelineParameters = @('AuditObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObjectWithMaxFiles'
            MockExpectedPipelineParameters = @('AuditObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObjectWithMaxRolloverFiles'
            MockExpectedPipelineParameters = @('AuditObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObjectWithSizeAndMaxFiles'
            MockExpectedPipelineParameters = @('AuditObject')
        }
        @{
            MockCommandName                = 'Set-SqlDscAudit'
            MockParameterSetName           = 'AuditObjectWithSizeAndMaxRolloverFiles'
            MockExpectedPipelineParameters = @('AuditObject')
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscAudit').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Set-SqlDscAudit'
            MockParameterName  = 'OnFailure'
            MockExpectedValues = @('Continue', 'FailOperation', 'Shutdown')
        }
        @{
            MockCommandName    = 'Set-SqlDscAudit'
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
            MockCommandName   = 'Set-SqlDscAudit'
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
        $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscAudit').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Audit')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When setting an audit by an ServerObject' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            Mock -CommandName Get-SqlDscAudit -MockWith {
                <#
                    The Audit object is created in the script scope so that the
                    properties can be validated.
                #>
                $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $mockServerObject,
                    'Log1'
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                        $script:mockMethodAlterCallCount += 1
                    } -PassThru -Force

                return $script:mockAuditObject
            }

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name         = 'Log1'
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -Confirm:$false -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -Force -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -WhatIf -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-BeFalsy

                $mockMethodAlterCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | Set-SqlDscAudit -Name 'Log1' -QueueDelay 1000 -Force

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
            }
        }
    }

    Context 'When setting an audit by an AuditObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'
        }

        BeforeEach {
            $mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
            }

            $script:mockMethodAlterCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -Confirm:$false -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -Force -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -WhatIf -QueueDelay 1000 @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-BeFalsy

                $mockMethodAlterCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter AuditObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockAuditObject | Set-SqlDscAudit -QueueDelay 1000 -Force

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.QueueDelay | Should-Be 1000

                $mockMethodAlterCallCount | Should-Be 1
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
                Path         = Get-TemporaryFolder
                Name         = 'Log1'
            }

            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Audit_PathParameterValueInvalid
            }

            $mockErrorMessage = "Cannot validate argument on parameter 'Path'. " + ($mockErrorMessage -f (Get-TemporaryFolder))

            $null = { Set-SqlDscAudit @mockNewSqlDscAuditParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When adding an file audit and passing an invalid MaximumFileSize' {
        It 'Should throw the correct error when the value is <_>' -ForEach @(1, 2147483648) {
            $mockNewSqlDscAuditParameters = @{
                ServerObject    = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                Name            = 'Log1'
                MaximumFileSize = $_
            }

            $mockErrorMessage = 'Cannot validate argument on parameter ''MaximumFileSize''. '
            $mockErrorMessage += InModuleScope -ScriptBlock {
                $script:localizedData.Audit_MaximumFileSizeParameterValueInvalid
            }

            $null = { Set-SqlDscAudit @mockNewSqlDscAuditParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When adding an file audit and passing an invalid QueueDelay' {
        It 'Should throw the correct error when the value is <_>' -ForEach @(1, 457, 999, 2147483648) {
            $mockNewSqlDscAuditParameters = @{
                ServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                Name         = 'Log1'
                QueueDelay   = $_
            }

            $mockErrorMessage = 'Cannot validate argument on parameter ''QueueDelay''. '
            $mockErrorMessage += InModuleScope -ScriptBlock {
                $script:localizedData.Audit_QueueDelayParameterValueInvalid
            }

            $null = { Set-SqlDscAudit @mockNewSqlDscAuditParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
        }
    }

    Context 'When passing file audit optional parameter Path' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -Path (Get-TemporaryFolder) @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.FilePath | Should-Be (Get-TemporaryFolder)

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing file audit optional parameters MaximumFileSize and MaximumFileSizeUnit' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -MaximumFileSize 1000 -MaximumFileSizeUnit 'Megabyte' @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumFileSize | Should-Be 1000
            $mockAuditObject.MaximumFileSizeUnit | Should-Be 'Mb'

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing file audit optional parameters MaximumFiles' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -MaximumFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumFiles | Should-Be 2

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing file audit optional parameters MaximumFiles and ReserveDiskSpace' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -MaximumFiles 2 -ReserveDiskSpace @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumFiles | Should-Be 2
            $mockAuditObject.ReserveDiskSpace | Should-BeTrue

            $mockMethodAlterCallCount | Should-Be 1
        }

        Context 'When ReserveDiskSpace is set to $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Set-SqlDscAudit -MaximumFiles 2 -ReserveDiskSpace:$false @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.MaximumFiles | Should-Be 2
                $mockAuditObject.ReserveDiskSpace | Should-BeFalse

                $mockMethodAlterCallCount | Should-Be 1
            }
        }
    }

    Context 'When passing file audit optional parameters MaximumRolloverFiles' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -MaximumRolloverFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumRolloverFiles | Should-Be 2

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing audit optional parameter AuditGuid' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            # Set a different initial GUID
            $script:mockAuditObject.Guid = 'a1111111-1111-1111-1111-111111111111'

            Mock -CommandName ConvertTo-AuditNewParameterSet -MockWith {
                return @{
                    ServerObject = $AuditObject.Parent
                    Name         = $AuditObject.Name
                    LogType      = 'ApplicationLog'
                    AuditGuid    = $AuditGuid
                }
            }

            Mock -CommandName Remove-SqlDscAudit

            Mock -CommandName New-SqlDscAudit -MockWith {
                $newAudit = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $ServerObject,
                    $Name
                )

                # Add the Alter method
                $newAudit | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -Force

                # Set the Guid property directly on the SMO object (convert string to GUID)
                # PowerShell should automatically convert the string to a GUID when assigning
                if ($null -ne $AuditGuid -and $AuditGuid -ne '')
                {
                    $newAudit.Guid = $AuditGuid
                }

                return $newAudit
            }

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should recreate the audit with the new GUID without a follow-up alteration' {
            $result = Set-SqlDscAudit -AuditGuid 'b5962b93-a359-42ef-bf1e-193e8a5f6222' -AllowAuditGuidChange -PassThru @mockDefaultParameters

            $result | Should-BeTruthy -Because 'PassThru should return the audit object'
            $result.Name | Should-Be 'Log1' -Because 'The audit name should match'
            $result.Guid | Should-Be 'b5962b93-a359-42ef-bf1e-193e8a5f6222' -Because 'The GUID should be set to the new value'

            $mockMethodAlterCallCount | Should-Be 0

            # Verify the helper function was called with correct GUID
            Should-Invoke -CommandName ConvertTo-AuditNewParameterSet -Exactly -ParameterFilter {
                $AuditGuid -eq 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
            } -Scope It -Times 1

            # Verify the audit was removed
            Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 1

            # Verify the audit was recreated with PassThru and the correct GUID
            Should-Invoke -CommandName New-SqlDscAudit -Exactly -ParameterFilter {
                $PassThru.IsPresent -and $AuditGuid -eq 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
            } -Scope It -Times 1
        }

        Context 'When AuditGuid is same as existing GUID' {
            It 'Should not recreate the audit but still call Alter' {
                $mockAuditObject.Guid = 'b5962b93-a359-42ef-bf1e-193e8a5f6222'

                Set-SqlDscAudit -AuditGuid 'b5962b93-a359-42ef-bf1e-193e8a5f6222' -AllowAuditGuidChange @mockDefaultParameters

                # Should not invoke helper functions when GUID is not changing
                Should-Invoke -CommandName ConvertTo-AuditNewParameterSet -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlDscAudit -Exactly -Scope It -Times 0

                # Alter() is still called even when no property values change
                $mockMethodAlterCallCount | Should-Be 1 -Because 'Alter() is always called in the normal update path'
            }
        }

        Context 'When AuditGuid is same as existing GUID but other properties change' {
            It 'Should update properties without recreating the audit' {
                # Set the existing GUID and QueueDelay
                $mockAuditObject.Guid = 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
                $mockAuditObject.QueueDelay = 500

                # Call with same GUID but different QueueDelay
                Set-SqlDscAudit -AuditGuid 'b5962b93-a359-42ef-bf1e-193e8a5f6222' -QueueDelay 1000 -AllowAuditGuidChange @mockDefaultParameters

                # Should not invoke helper functions when GUID is not changing
                Should-Invoke -CommandName ConvertTo-AuditNewParameterSet -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlDscAudit -Exactly -Scope It -Times 0

                # Verify the property was updated
                $mockAuditObject.QueueDelay | Should-Be 1000 -Because 'QueueDelay should be updated to the new value'

                # Alter() should be called to persist the property change
                $mockMethodAlterCallCount | Should-Be 1 -Because 'Alter() is called to update the property'
            }
        }

        Context 'When trying to change AuditGuid without AllowAuditGuidChange parameter' {
            It 'Should throw the correct error' {
                # Ensure the GUID is different from what we're trying to set
                $mockAuditObject.Guid = 'a1111111-1111-1111-1111-111111111111'

                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Audit_AuditGuidChangeRequiresAllowParameter -f 'Log1'
                }

                $null = { Set-SqlDscAudit -AuditGuid 'b5962b93-a359-42ef-bf1e-193e8a5f6222' @mockDefaultParameters -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        Context 'When passing an invalid GUID' {
            It 'Should throw the correct error' {
                $mockErrorMessage = 'Cannot validate argument on parameter ''AuditGuid''. The argument "not a guid" does not match the "^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$" pattern.'

                # Escape bracket so that Should -Throw works.
                $mockErrorMessage = $mockErrorMessage -replace '\[', '`['

                $null = { Set-SqlDscAudit -AuditGuid 'not a guid' @mockDefaultParameters } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage + '*')
            }
        }
    }

    Context 'When passing audit optional parameter OnFailure' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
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
                Set-SqlDscAudit -OnFailure $MockOnFailureValue @mockDefaultParameters

                # This is the object created by the mock and modified by the command.
                $mockAuditObject.Name | Should-Be 'Log1'
                $mockAuditObject.OnFailure | Should-Be $MockOnFailureValue

                $mockMethodAlterCallCount | Should-Be 1
            }
        }
    }

    Context 'When passing audit optional parameter QueueDelay' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -QueueDelay 1000 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.QueueDelay | Should-Be 1000

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing audit optional parameter Filter' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -AuditFilter "([server_principal_name] like '%ADMINISTRATOR'" @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.Filter | Should-Be "([server_principal_name] like '%ADMINISTRATOR'"

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing optional parameter PassThru' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            $newSqlDscAuditResult = Set-SqlDscAudit -QueueDelay 1000 -PassThru @mockDefaultParameters

            $newSqlDscAuditResult.Name | Should-Be 'Log1'
            $newSqlDscAuditResult.QueueDelay | Should-Be 1000

            $mockMethodAlterCallCount | Should-Be 1
        }
    }

    Context 'When passing optional parameter Refresh' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'Refresh' -Value {
                    $script:mockMethodRefreshCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
            $script:mockMethodRefreshCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            Set-SqlDscAudit -QueueDelay 1000 -Refresh @mockDefaultParameters

            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.QueueDelay | Should-Be 1000

            $mockMethodAlterCallCount | Should-Be 1
            $mockMethodRefreshCallCount | Should-Be 1
        }
    }

    Context 'When changing AuditGuid with AllowAuditGuidChange and other properties' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $mockNextAuditObject = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServerObject, 'Log2')

            # Set a different initial GUID
            $script:mockAuditObject.Guid = 'a1111111-1111-1111-1111-111111111111'

            Mock -CommandName ConvertTo-AuditNewParameterSet -MockWith {
                return @{
                    ServerObject = $AuditObject.Parent
                    Name         = $AuditObject.Name
                    LogType      = 'ApplicationLog'
                    AuditGuid    = $AuditGuid
                }
            }

            Mock -CommandName Remove-SqlDscAudit

            Mock -CommandName New-SqlDscAudit -MockWith {
                $newAudit = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $ServerObject,
                    $Name
                )

                # Add the Alter method
                $newAudit | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -Force

                # Set the Guid property directly on the SMO object (convert string to GUID)
                # PowerShell should automatically convert the string to a GUID when assigning
                if ($null -ne $AuditGuid -and $AuditGuid -ne '')
                {
                    $newAudit.Guid = $AuditGuid
                }

                return $newAudit
            }

        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should recreate both audits with the requested GUID and apply other property changes' {
            $guid = 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
            $result = @($mockAuditObject, $mockNextAuditObject) |
                Set-SqlDscAudit -AuditGuid $guid -AllowAuditGuidChange -QueueDelay 1000 -Force -PassThru

            # Verify the helper function was called with correct GUID
            Should-Invoke -CommandName ConvertTo-AuditNewParameterSet -Exactly -ParameterFilter {
                $AuditGuid -eq 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
            } -Scope It -Times 2

            # Verify the audit was removed
            Should-Invoke -CommandName Remove-SqlDscAudit -Exactly -Scope It -Times 2

            # Verify the audit was recreated with PassThru and the correct GUID
            Should-Invoke -CommandName New-SqlDscAudit -Exactly -ParameterFilter {
                $PassThru.IsPresent -and $AuditGuid -eq 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
            } -Scope It -Times 2

            $result.Count | Should-Be 2
            $result[0].Name | Should-Be 'Log1'
            $result[1].Name | Should-Be 'Log2'
            $result[0].QueueDelay | Should-Be 1000
            $result[1].QueueDelay | Should-Be 1000
            $result[0].Guid | Should-Be $guid
            $result[1].Guid | Should-Be $guid
            $mockMethodAlterCallCount | Should-Be 2
        }
    }

    BeforeDiscovery {
        $replacementFailures = @(
            @{
                MockFailureStage          = 'conversion'
                MockExpectedRemovalCalls  = 0
                MockCreationCalls         = 2
                MockCreationCallsWithStop = 1
            }
            @{
                MockFailureStage          = 'removal'
                MockExpectedRemovalCalls  = 1
                MockCreationCalls         = 2
                MockCreationCallsWithStop = 1
            }
            @{
                MockFailureStage          = 'creation'
                MockExpectedRemovalCalls  = 1
                MockCreationCalls         = 3
                MockCreationCallsWithStop = 2
            }
        )
    }

    Context 'When GUID replacement fails during <MockFailureStage>' -ForEach $replacementFailures {
        BeforeAll {
            Mock -CommandName ConvertTo-AuditNewParameterSet -MockWith {
                if ($AuditObject.UserData.FailureStage -eq 'conversion')
                {
                    throw [System.InvalidOperationException]::new('Audit conversion failed')
                }

                return @{
                    ServerObject = $AuditObject.Parent
                    Name         = $AuditObject.Name
                    LogType      = 'ApplicationLog'
                    AuditGuid    = $AuditGuid
                }
            }

            Mock -CommandName New-SqlDscAudit -MockWith {
                if ($ServerObject.FailCreation -and $Name -eq 'Sales')
                {
                    throw [System.InvalidOperationException]::new('Audit creation failed')
                }

                $createdAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($ServerObject, $Name)
                $createdAudit.Guid = $AuditGuid
                $createdAudit | Add-Member -MemberType ScriptMethod -Name Alter -Value {}
                return $createdAudit
            }
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer | Add-Member -NotePropertyName FailCreation -NotePropertyValue ($MockFailureStage -eq 'creation')
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Sales')
            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Billing')
            $mockFirstAudit.UserData = @{ FailureStage = ''; RemovalCalls = 0 }
            $mockNextAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServer, 'Inventory')
            $mockAudit.UserData = @{ FailureStage = $MockFailureStage; RemovalCalls = 0 }
            $mockNextAudit.UserData = @{ FailureStage = ''; RemovalCalls = 0 }

            foreach ($audit in @($mockFirstAudit, $mockAudit, $mockNextAudit))
            {
                $audit | Add-Member -MemberType ScriptMethod -Name DropIfExists -Value {
                    $this.UserData.RemovalCalls += 1

                    if ($this.UserData.FailureStage -eq 'removal')
                    {
                        throw [System.InvalidOperationException]::new('Audit removal failed')
                    }
                }
            }

            $replacementParameters = @{
                AuditGuid            = 'b5962b93-a359-42ef-bf1e-193e8a5f6222'
                AllowAuditGuidChange = $true
                QueueDelay           = 2000
                Force                = $true
                PassThru             = $true
            }
        }

        It 'Should replace the first and third audits with ErrorAction Continue' {
            $mockResult = @(@($mockFirstAudit, $mockAudit, $mockNextAudit) | Set-SqlDscAudit @replacementParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0].Name | Should-Be 'Billing'
            $mockResult[0].QueueDelay | Should-Be 2000
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException() | Should-HaveType ([System.InvalidOperationException])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be "Audit $MockFailureStage failed"
            $mockResult[2].Name | Should-Be 'Inventory'
            $mockResult[2].QueueDelay | Should-Be 2000
            $mockFirstAudit.UserData.RemovalCalls | Should-Be 1
            $mockAudit.UserData.RemovalCalls | Should-Be $MockExpectedRemovalCalls
            $mockNextAudit.UserData.RemovalCalls | Should-Be 1
            Should-Invoke -CommandName New-SqlDscAudit -Exactly -Times $MockCreationCalls -Scope It
        }

        It 'Should skip the third replacement with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                @($mockFirstAudit, $mockAudit, $mockNextAudit) | Set-SqlDscAudit @replacementParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException() | Should-HaveType ([System.InvalidOperationException])
            $mockError.Exception.GetBaseException().Message | Should-Be "Audit $MockFailureStage failed"
            $mockResult.Count | Should-Be 1
            $mockResult[0].Name | Should-Be 'Billing'
            $mockResult[0].QueueDelay | Should-Be 2000
            $mockFirstAudit.UserData.RemovalCalls | Should-Be 1
            $mockAudit.UserData.RemovalCalls | Should-Be $MockExpectedRemovalCalls
            $mockNextAudit.UserData.RemovalCalls | Should-Be 0
            Should-Invoke -CommandName New-SqlDscAudit -Exactly -Times $MockCreationCallsWithStop -Scope It
        }
    }

    Context 'When switching from MaximumRolloverFiles to MaximumFiles' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockAuditObject.MaximumRolloverFiles = 10

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            $mockAuditObject.MaximumRolloverFiles | Should-Be 10 -Because 'there has to be a value greater than 0 in the object that is passed to the command in this test'

            Set-SqlDscAudit -MaximumFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumRolloverFiles | Should-Be 0
            $mockAuditObject.MaximumFiles | Should-Be 2

            $mockMethodAlterCallCount | Should-Be 2 -Because 'the call to Alter() need to happen twice, first to set MaximumRolloverFiles to 0, then another to set MaximumFiles to the new value'
        }
    }

    Context 'When switching from MaximumFiles to MaximumRolloverFiles' {
        BeforeAll {
            $script:mockAuditObject = $null

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $script:mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterCallCount += 1
                } -PassThru -Force

            $script:mockAuditObject.MaximumFiles = 10

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
                Force       = $true
            }
        }

        BeforeEach {
            $script:mockMethodAlterCallCount = 0
        }

        It 'Should call the mocked method and have correct values in the object' {
            $mockAuditObject.MaximumFiles | Should-Be 10 -Because 'there has to be a value greater than 0 in the object that is passed to the command in this test'

            Set-SqlDscAudit -MaximumRolloverFiles 2 @mockDefaultParameters

            # This is the object created by the mock and modified by the command.
            $mockAuditObject.Name | Should-Be 'Log1'
            $mockAuditObject.MaximumFiles | Should-Be 0
            $mockAuditObject.MaximumRolloverFiles | Should-Be 2

            $mockMethodAlterCallCount | Should-Be 2 -Because 'the call to Alter() need to happen twice, first to set MaximumFiles to 0, then another to set MaximumRolloverFiles to the new value'
        }
    }
}
