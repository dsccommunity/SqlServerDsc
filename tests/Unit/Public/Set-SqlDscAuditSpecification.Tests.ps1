[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Set-SqlDscAuditSpecification'
                MockParameterSetName           = 'Exact'
                MockExpectedParameters         = '-ServerObject <Server> -Name <string> [-AuditName <string>] [-ActionGroups <string[]>] [-Enabled] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Set-SqlDscAuditSpecification'
                MockParameterSetName           = 'Partial'
                MockExpectedParameters         = '-ServerObject <Server> -Name <string> [-AuditName <string>] [-ActionGroupsInclude <string[]>] [-ActionGroupsExclude <string[]>] [-Enabled] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        )
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Set-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 2
    }

    It 'Should use Exact as the default parameter set' {
        (Get-Command -Name 'Set-SqlDscAuditSpecification').DefaultParameterSet | Should-Be 'Exact'
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach $mockSets {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach $mockSets {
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
        $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @() -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscAuditSpecification').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    BeforeEach {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Finance')
        $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Logins')
        $mockItem.Enabled = $true
        $mockItem.AuditName = 'History'
        $mockItem.Guid = [System.Guid]::NewGuid()
        $mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('FailedLoginGroup'))
        $mockServer.ServerAuditSpecifications.Add($mockItem)
    }

    Context 'When only the enabled state changes' {
        It 'Should preserve the audit and groups' {
            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -Enabled:$false -Force

            $mockItem.DisableCount | Should-Be 1
            $mockItem.EnableCount | Should-Be 0
            $mockItem.AlterCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 0
            $mockItem.AddCount | Should-Be 0
        }

        It 'Should enable a disabled specification' {
            $mockItem.Enabled = $false

            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -Enabled -Force

            $mockItem.EnableCount | Should-Be 1
            $mockItem.DisableCount | Should-Be 0
        }

        It 'Should skip the second read and all writes with WhatIf' {
            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -Enabled:$false -WhatIf

            $mockItem.RefreshCount | Should-Be 1
            $mockItem.DisableCount | Should-Be 0
        }
    }

    Context 'When the caller cancels an action group update' {
        BeforeDiscovery {
            $mockCases = @(
                @{
                    MockAction = 'Continue'
                    MockStream = 'Error'
                }
                @{
                    MockAction = 'Stop'
                    MockStream = 'Warning'
                }
            )
        }

        BeforeEach {
            # Run the command in a separate pipeline so Stop() can mimic Ctrl+C without stopping Pester.
            $mockPipeline = [System.Management.Automation.PowerShell]::Create()
            $mockReady = [System.Threading.ManualResetEventSlim]::new()
        }

        AfterEach {
            $mockPipeline.Dispose()
            $mockReady.Dispose()
        }

        # The command temporarily disables the audit specification during an update.
        # Ctrl+C can bypass the usual error handler. If recovery fails, the caller
        # needs to know that the specification may still be disabled.
        It 'Should report a failed rollback on the <MockStream> stream with ErrorAction <MockAction>' -ForEach $mockCases {
            $mockItem.MockRemoveException = 'Rollback failed'

            $null = $mockPipeline.AddScript({
                param ($mockServer, $mockItem, $mockReady, $mockAction)

                Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
                Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name AddAuditSpecificationDetail -Force -Value {
                    $this.Details.Add($args[0])
                    $mockReady.Set()
                    Start-Sleep -Seconds 30
                }

                $mockParameters = @{
                    ServerObject        = $mockServer
                    Name                = 'Logins'
                    ActionGroupsInclude = 'AuditChangeGroup'
                    ErrorAction         = $mockAction
                    Force               = $true
                }

                Set-SqlDscAuditSpecification @mockParameters
            }).AddArgument($mockServer).AddArgument($mockItem).AddArgument($mockReady).AddArgument($MockAction)

            $null = $mockPipeline.BeginInvoke()
            $mockReady.Wait([System.TimeSpan]::FromSeconds(15)) | Should-BeTrue
            $mockPipeline.Stop()

            if ($MockStream -eq 'Warning')
            {
                $mockPipeline.Streams.Warning.Count | Should-Be 1
            }

            $mockRollbackFailures = $mockPipeline.Streams.$MockStream.Where({
                $_.ToString() -like '*Logins*AuditChangeGroup*Rollback failed*'
            })

            $mockRollbackFailures.Count | Should-BeGreaterThan 0
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should create an error if cancellation skips the update error handler and recovery fails' {
            $mockItem.MockEnableException = 'Enable failed'

            $null = $mockPipeline.AddScript({
                param ($mockServer, $mockItem, $mockReady)

                Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
                Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Disable -Force -Value {
                    $this.Enabled = $false
                    $mockReady.Set()
                    Start-Sleep -Seconds 30
                }

                Set-SqlDscAuditSpecification -ServerObject $mockServer -Name 'Logins' -ActionGroupsInclude AuditChangeGroup -Force
            }).AddArgument($mockServer).AddArgument($mockItem).AddArgument($mockReady)

            $null = $mockPipeline.BeginInvoke()
            $mockReady.Wait([System.TimeSpan]::FromSeconds(15)) | Should-BeTrue
            $mockPipeline.Stop()

            $mockRecoveryFailures = $mockPipeline.Streams.Error.Where({
                $_.FullyQualifiedErrorId -like 'SSDAS0022*' -and $_.ErrorDetails.Message -like '*Logins*Enable failed*'
            })

            $mockRecoveryFailures.Count | Should-BeGreaterThan 0
            $mockItem.AddCount | Should-Be 0
        }
    }

    Context 'When the audit or groups change' {
        BeforeAll {
            $mockTarget = [Microsoft.SqlServer.Management.Smo.Audit]::new()
            $mockTarget.Name = 'Security'
            $mockTarget.Guid = [System.Guid]::NewGuid()
            Mock -CommandName Get-SqlDscAudit -MockWith { $mockTarget }
        }

        It 'Should update the audit and only the changed groups before restoring the enabled state' {
            $mockParameters = @{
                Name         = 'Logins'
                AuditName    = 'Security'
                ActionGroups = @('AuditChangeGroup', 'AuditChangeGroup', 'SuccessfulLoginGroup')
            }

            $mockServer | Set-SqlDscAuditSpecification @mockParameters -Force

            $mockItem.DisableCount | Should-Be 1
            $mockItem.AlterCount | Should-Be 1
            $mockItem.AuditName | Should-Be 'Security'
            $mockItem.AddCount | Should-Be 2
            $mockItem.RemoveCount | Should-Be 1
            $mockItem.EnableCount | Should-Be 1
            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('AuditChangeGroup', 'SuccessfulLoginGroup') -IgnoreOrder
        }

        It 'Should retain unchanged groups and honor an explicit false' {
            $mockGroups = @('FailedLoginGroup', 'SuccessfulLoginGroup')

            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups $mockGroups -Enabled:$false -Force

            $mockItem.AddCount | Should-Be 1
            $mockItem.RemoveCount | Should-Be 0
            $mockItem.DisableCount | Should-Be 1
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should skip all writes for a matching audit identifier and action group' {
            $mockItem.Guid = $mockTarget.Guid

            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -ActionGroups FailedLoginGroup -Force

            $mockItem.DisableCount | Should-Be 0
            $mockItem.AlterCount | Should-Be 0
            $mockItem.AddCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 0
        }

        It 'Should reject an audit in use before disabling the specification' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Other')
            $mockOther.Guid = $mockTarget.Guid
            $mockServer.ServerAuditSpecifications.Add($mockOther)

            $mockError = { $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -Force -ErrorAction 'Stop' } |
                Should-Throw

            $mockError.FullyQualifiedErrorId | Should-BeLikeString 'SSDAS0005*'
            $mockItem.DisableCount | Should-Be 0
        }

        It 'Should restore the enabled state if the audit change fails' {
            $mockItem.MockAlterException = 'Alter failed'

            $null = { $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Alter failed*'

            $mockItem.EnableCount | Should-Be 1
        }
    }

    Context 'When another connection changes the specification during confirmation' {
        It 'Should replace the groups present after confirmation' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.RefreshCount++

                if ($this.RefreshCount -eq 2)
                {
                    $this.Details.Clear()
                    $this.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
                }
            }

            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups FailedLoginGroup, SuccessfulLoginGroup -Force

            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('FailedLoginGroup', 'SuccessfulLoginGroup') -IgnoreOrder
            $mockItem.AddCount | Should-Be 2
            $mockItem.RemoveCount | Should-Be 1
        }

        It 'Should apply only the remaining partial changes and keep a stop made before confirmation' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.RefreshCount++

                if ($this.RefreshCount -eq 2)
                {
                    $this.Enabled = $false
                    $this.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('SuccessfulLoginGroup'))
                    $this.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
                }
            }

            $mockChanges = @{
                Name                = 'Logins'
                ActionGroupsInclude = 'SuccessfulLoginGroup'
                ActionGroupsExclude = 'BackupRestoreGroup'
            }

            $mockServer | Set-SqlDscAuditSpecification @mockChanges -Force

            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('FailedLoginGroup', 'SuccessfulLoginGroup') -IgnoreOrder
            $mockItem.AddCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 1
            $mockItem.DisableCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should leave collection running if the requested groups now match' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.RefreshCount++

                if ($this.RefreshCount -eq 2)
                {
                    $this.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('SuccessfulLoginGroup'))
                }
            }

            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroupsInclude SuccessfulLoginGroup -Force

            $mockItem.DisableCount | Should-Be 0
            $mockItem.AddCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 0
        }
    }

    Context 'When reading the groups fails after confirmation' {
        It 'Should report the failure before disabling the specification' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.RefreshCount++

                if ($this.RefreshCount -eq 2)
                {
                    $this.MockReadException = 'Second read failed'
                }
            }

            $mockError = { $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups AuditChangeGroup -Force -ErrorAction 'Stop' } |
                Should-Throw

            $mockError.Exception.Message | Should-BeLikeString '*Second read failed*'
            $mockItem.DisableCount | Should-Be 0
            $mockItem.AddCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 0
        }
    }

    Context 'When enabling the specification fails after an update' {
        BeforeDiscovery {
            $mockFailures = @(
                @{
                    MockOperation = 'Alter'
                    MockChanges   = @{ AuditName = 'Security' }
                }
                @{
                    MockOperation = 'Add'
                    MockChanges   = @{ ActionGroupsInclude = 'AuditChangeGroup' }
                }
                @{
                    MockOperation = 'Remove'
                    MockChanges   = @{ ActionGroupsExclude = 'FailedLoginGroup' }
                }
            )
        }

        BeforeAll {
            $mockTarget = [Microsoft.SqlServer.Management.Smo.Audit]::new()
            $mockTarget.Name = 'Security'
            $mockTarget.Guid = [System.Guid]::NewGuid()
            Mock -CommandName Get-SqlDscAudit -MockWith { $mockTarget }
        }

        It 'Should keep the <MockOperation> error and include the recovery failure' -ForEach $mockFailures {
            $mockItem."Mock${MockOperation}Exception" = "$MockOperation failed"
            $mockItem.MockEnableException = 'Enable failed'

            $mockError = { $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' @MockChanges -Force } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString "*$MockOperation failed*"
            $mockError.ErrorDetails.Message | Should-BeLikeString "*$MockOperation failed*Enable failed*"
        }

        It 'Should keep a completed update and stop with the successful and failed actions' {
            $mockItem.MockEnableException = 'Enable failed'

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -ActionGroups AuditChangeGroup -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockItem.AlterCount | Should-Be 1
            $mockItem.AuditName | Should-Be 'Security'
            $mockItem.Details[0].Action | Should-Be 'AuditChangeGroup'
            $mockError.Exception.Message | Should-BeLikeString '*Enable failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Logins*History*Security*AuditChangeGroup*FailedLoginGroup*Enable failed*'
        }
    }

    Context 'When a definition change fails' {
        BeforeAll {
            $mockTarget = [Microsoft.SqlServer.Management.Smo.Audit]::new()
            $mockTarget.Name = 'Security'
            $mockTarget.Guid = [System.Guid]::NewGuid()
            Mock -CommandName Get-SqlDscAudit -MockWith { $mockTarget }
        }

        It 'Should restore the audit and only the groups changed before a failed removal' {
            $mockOriginalGuid = $mockItem.Guid
            $mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Alter -Force -Value {
                $this.AlterCount++
                if ($this.AlterCount -eq 1)
                {
                    $this.Guid = $mockTarget.Guid
                }
                else
                {
                    $this.Guid = $mockOriginalGuid
                }
            }

            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name RemoveAuditSpecificationDetail -Force -Value {
                $this.RemoveCount++

                if ($args[0].Action -eq 'FailedLoginGroup')
                {
                    throw 'Removal failed'
                }

                $null = $this.Details.Remove($args[0])
            }

            $mockChanges = @{
                Name                = 'Logins'
                AuditName           = 'Security'
                ActionGroupsInclude = 'AuditChangeGroup'
                ActionGroupsExclude = 'FailedLoginGroup'
                Enabled             = $false
            }

            $mockResult = @($mockServer | Set-SqlDscAuditSpecification @mockChanges -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0].ErrorDetails.Message | Should-BeLikeString '*History*Security*AuditChangeGroup*FailedLoginGroup*Removal failed*AuditChangeGroup*Security*History*'
            $mockItem.AuditName | Should-Be 'History'
            $mockItem.AlterCount | Should-Be 2
            $mockItem.AddCount | Should-Be 1
            $mockItem.RemoveCount | Should-Be 2
            $mockItem.Enabled | Should-BeTrue
            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('FailedLoginGroup', 'BackupRestoreGroup') -IgnoreOrder
        }

        It 'Should stop without enabling the specification if the original audit cannot be restored' {
            $mockItem.MockRemoveException = 'Removal failed'
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Alter -Force -Value {
                $this.AlterCount++

                if ($this.AlterCount -eq 2)
                {
                    throw 'Audit unavailable'
                }

                $this.Guid = $mockTarget.Guid
            }

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -ActionGroups @() -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Removal failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Removal failed*History*Audit unavailable*'
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should avoid changing a different audit selected by another session during recovery' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name RemoveAuditSpecificationDetail -Force -Value {
                $this.Guid = [System.Guid]::NewGuid()
                $this.AuditName = 'Other'
                throw 'Removal failed'
            }

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -AuditName 'Security' -ActionGroups @() -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockError.ErrorDetails.Message | Should-BeLikeString '*Removal failed*Other*'
            $mockItem.AuditName | Should-Be 'Other'
            $mockItem.AlterCount | Should-Be 1
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should report both successful additions and the failed group before undoing the additions' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name AddAuditSpecificationDetail -Force -Value {
                if ($args[0].Action -eq 'SuccessfulLoginGroup')
                {
                    throw 'Addition failed'
                }

                $this.Details.Add($args[0])
            }

            $mockGroups = @('AuditChangeGroup', 'BackupRestoreGroup', 'SuccessfulLoginGroup')
            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups $mockGroups -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.ErrorDetails.Message | Should-BeLikeString '*AuditChangeGroup*BackupRestoreGroup*SuccessfulLoginGroup*Addition failed*AuditChangeGroup*BackupRestoreGroup*'
            $mockItem.Details.Count | Should-Be 1
            $mockItem.Details[0].Action | Should-Be 'FailedLoginGroup'
            $mockItem.RemoveCount | Should-Be 2
            $mockItem.Enabled | Should-BeTrue
        }

        It 'Should restore groups removed before SQL Server reported an error and keep a disabled specification off' {
            $mockItem.Enabled = $false
            $mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name RemoveAuditSpecificationDetail -Force -Value {
                $null = $this.Details.Remove($args[0])

                if ($args[0].Action -eq 'BackupRestoreGroup')
                {
                    throw 'Lost response'
                }
            }

            $null = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups @() -Enabled -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage '*Lost response*'

            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('FailedLoginGroup', 'BackupRestoreGroup') -IgnoreOrder
            $mockItem.AddCount | Should-Be 2
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should stop without enabling the specification if undoing an addition fails' {
            $mockItem.MockRemoveException = 'Removal failed'

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups AuditChangeGroup -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Removal failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*AuditChangeGroup*FailedLoginGroup*Removal failed*AuditChangeGroup*Removal failed*'
            $mockItem.EnableCount | Should-Be 0
            $mockItem.Enabled | Should-BeFalse
        }

        It 'Should stop without enabling the specification if adding a removed group back fails' {
            $mockItem.MockAddException = 'Rollback failed'
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name RemoveAuditSpecificationDetail -Force -Value {
                $null = $this.Details.Remove($args[0])
                throw 'Removal failed'
            }

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups @() -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Removal failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Removal failed*FailedLoginGroup*Rollback failed*'
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should stop without enabling the specification if the server state cannot be read during recovery' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name AddAuditSpecificationDetail -Force -Value {
                $this.MockReadException = 'Read failed'
                throw 'Addition failed'
            }

            $mockError = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroupsInclude AuditChangeGroup -Force
            } | Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Addition failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Addition failed*Read failed*'
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should skip all definition changes if disabling fails' {
            $mockItem.MockDisableException = 'Disable failed'

            $null = {
                $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups AuditChangeGroup -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage '*Disable failed*'

            $mockItem.AddCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 0
        }
    }

    Context 'When the caller manages part of the list' {
        It 'Should keep unrelated groups and add and remove only the requested groups' {
            $mockItem.Details.Add([Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new('BackupRestoreGroup'))
            $mockChanges = @{
                Name                = 'Logins'
                ActionGroupsInclude = 'AuditChangeGroup'
                ActionGroupsExclude = 'FailedLoginGroup'
            }

            $mockServer | Set-SqlDscAuditSpecification @mockChanges -Force

            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('BackupRestoreGroup', 'AuditChangeGroup') -IgnoreOrder
            $mockItem.RemoveCount | Should-Be 1
            $mockItem.AddCount | Should-Be 1
        }

        It 'Should preserve existing groups with only an inclusion' {
            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroupsInclude AuditChangeGroup -Force

            $mockItem.AddCount | Should-Be 1
            $mockItem.RemoveCount | Should-Be 0
        }

        It 'Should remove the last group with only an exclusion' {
            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroupsExclude FailedLoginGroup -Force

            $mockItem.AddCount | Should-Be 0
            $mockItem.RemoveCount | Should-Be 1
        }

        It 'Should reject contradictory requests before disabling the specification' {
            $mockChanges = @{
                Name                = 'Logins'
                ActionGroupsInclude = 'AuditChangeGroup'
                ActionGroupsExclude = 'AuditChangeGroup'
            }

            $mockError = { $mockServer | Set-SqlDscAuditSpecification @mockChanges -Force -ErrorAction 'Stop' } |
                Should-Throw

            $mockError.FullyQualifiedErrorId | Should-BeLikeString 'SSDAS0006*'
            $mockItem.DisableCount | Should-Be 0
        }
    }

    Context 'When the caller requests an empty list' {
        It 'Should remove every group and retain the specification' {
            $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups @() -Force

            $mockItem.RemoveCount | Should-Be 1
            $mockItem.DropCount | Should-Be 0
        }
    }

    Context 'When the specification is absent' {
        It 'Should report a missing object without creating one' {
            $mockError = { $mockServer | Set-SqlDscAuditSpecification -Name 'Missing' -Enabled -Force -ErrorAction 'Stop' } |
                Should-Throw

            $mockError.FullyQualifiedErrorId | Should-BeLikeString 'SSDAS0004*'
            $mockServer.ServerAuditSpecifications.Count | Should-Be 1
        }
    }

    Context 'When the specification lookup fails on the first server' {
        It 'Should report only the read failure and update the next server' {
            $mockFailed = [Microsoft.SqlServer.Management.Smo.Server]::new('First')
            $mockFailed.ServerAuditSpecifications.MockRefreshException = 'Read failed'

            $mockResult = @(
                $mockFailed, $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -Enabled:$false -Force -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Read failed*'
            $mockItem.DisableCount | Should-Be 1
        }
    }

    Context 'When the target audit lookup fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith { throw 'Audit unavailable' }
        }

        It 'Should skip all requested changes on that server' {
            $mockChanges = @{
                Name      = 'Logins'
                AuditName = 'Security'
                Enabled   = $false
            }

            $mockResult = @(
                $mockServer | Set-SqlDscAuditSpecification @mockChanges -Force -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Audit unavailable*'
            $mockItem.DisableCount | Should-Be 0
            $mockItem.AlterCount | Should-Be 0
        }
    }

    Context 'When the group lookup fails' {
        It 'Should propagate the error before disabling the specification' {
            $mockItem.MockReadException = 'Groups unavailable'

            $null = { $mockServer | Set-SqlDscAuditSpecification -Name 'Logins' -ActionGroups AuditChangeGroup -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Groups unavailable*'

            $mockItem.DisableCount | Should-Be 0
        }
    }
}
