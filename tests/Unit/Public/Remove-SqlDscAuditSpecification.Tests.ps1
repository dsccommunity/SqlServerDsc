[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Remove-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Remove-SqlDscAuditSpecification'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedParameters         = '[-ServerObject] <Server> [-Name] <string> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        )
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Remove-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 1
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
        $mockOutputTypes = @((Get-Command -Name 'Remove-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @() -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscAuditSpecification').ScriptBlock.Attributes |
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

    Context 'When the specification is enabled' {
        It 'Should disable and drop it' {
            $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force

            $mockItem.DisableCount | Should-Be 1
            $mockItem.DropCount | Should-Be 1
        }

        It 'Should stop before removal if disabling fails' {
            $mockItem.MockDisableException = 'Disable failed'

            $null = { $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Disable failed*'

            $mockItem.DropCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should skip both operations with WhatIf' {
            $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -WhatIf

            $mockItem.DisableCount | Should-Be 0
            $mockItem.DropCount | Should-Be 0
        }
    }

    Context 'When the caller cancels removal while disabling the specification' {
        BeforeEach {
            $mockPipeline = [System.Management.Automation.PowerShell]::Create()
            $mockReady = [System.Threading.ManualResetEventSlim]::new()
        }

        AfterEach {
            $mockPipeline.Dispose()
            $mockReady.Dispose()
        }

        It 'Should enable the surviving specification without attempting to drop it' {
            $null = $mockPipeline.AddScript({
                param ($mockServer, $mockItem, $mockReady)

                Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
                Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Disable -Force -Value {
                    $this.Enabled = $false
                    $mockReady.Set()
                    Start-Sleep -Seconds 30
                }

                Remove-SqlDscAuditSpecification -ServerObject $mockServer -Name 'Logins' -Force
            }).AddArgument($mockServer).AddArgument($mockItem).AddArgument($mockReady)

            $null = $mockPipeline.BeginInvoke()
            $mockReady.Wait([System.TimeSpan]::FromSeconds(15)) | Should-BeTrue
            $mockPipeline.Stop()

            $mockItem.DropCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 1
            $mockItem.Enabled | Should-BeTrue
        }

        It 'Should report a failed recovery even with ErrorAction Stop' {
            $mockItem.MockEnableException = 'Enable failed'

            $null = $mockPipeline.AddScript({
                param ($mockServer, $mockItem, $mockReady)

                Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
                Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Disable -Force -Value {
                    $this.Enabled = $false
                    $mockReady.Set()
                    Start-Sleep -Seconds 30
                }

                Remove-SqlDscAuditSpecification -ServerObject $mockServer -Name 'Logins' -Force -ErrorAction 'Stop'
            }).AddArgument($mockServer).AddArgument($mockItem).AddArgument($mockReady)

            $null = $mockPipeline.BeginInvoke()
            $mockReady.Wait([System.TimeSpan]::FromSeconds(15)) | Should-BeTrue
            $mockPipeline.Stop()

            $mockPipeline.Streams.Warning.Count | Should-Be 1
            $mockPipeline.Streams.Warning[0].Message | Should-BeLikeString '*Logins*Enable failed*'
            $mockItem.DropCount | Should-Be 0
        }
    }

    Context 'When the specification is disabled' {
        It 'Should drop it directly' {
            $mockItem.Enabled = $false

            $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force

            $mockItem.DisableCount | Should-Be 0
            $mockItem.DropCount | Should-Be 1
        }
    }

    Context 'When the name is missing' {
        It 'Should leave other specifications unchanged' {
            $mockServer | Remove-SqlDscAuditSpecification -Name 'Missing' -Force

            $mockItem.DropCount | Should-Be 0
        }
    }

    Context 'When the specification lookup fails on the first server' {
        It 'Should report the failure and remove the specification on the next server' {
            $mockFailed = [Microsoft.SqlServer.Management.Smo.Server]::new('First')
            $mockFailed.ServerAuditSpecifications.MockRefreshException = 'Read failed'

            $mockResult = @(
                $mockFailed, $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-BeLikeString '*Read failed*'
            $mockItem.DropCount | Should-Be 1
        }
    }

    Context 'When disabling takes effect before the call fails' {
        BeforeEach {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Disable -Force -Value {
                $this.Enabled = $false
                throw 'Disable failed after the change'
            }
        }

        It 'Should restore the enabled state and report the original error without dropping the specification' {
            $mockResult = @(
                $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0].Exception.Message | Should-BeLikeString '*Disable failed after the change*'
            $mockItem.DropCount | Should-Be 0
            $mockItem.EnableCount | Should-Be 1
            $mockItem.Enabled | Should-BeTrue
        }

        It 'Should stop with both errors if recovery fails' {
            $mockItem.MockEnableException = 'Enable failed'

            $mockError = { $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Disable failed after the change*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Disable failed after the change*Enable failed*'
            $mockItem.DropCount | Should-Be 0
        }
    }

    Context 'When a drop fails' {
        It 'Should keep a previously disabled specification disabled' {
            $mockItem.Enabled = $false
            $mockItem.MockDropException = 'Drop failed'

            $null = { $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Drop failed*'

            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should skip recovery if the specification was removed before the call failed' {
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Drop -Force -Value {
                $null = $this.Parent.ServerAuditSpecifications.Remove($this)
                throw 'Drop response lost'
            }

            $mockResult = @(
                $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 1
            $mockResult[0].Exception.Message | Should-BeLikeString '*Drop response lost*'
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should restore event collection and propagate the failure' {
            $mockItem.MockDropException = 'Drop failed'

            $null = { $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Drop failed*'

            $mockItem.EnableCount | Should-Be 1
        }

        It 'Should keep the drop error and include the failure to enable the specification' {
            $mockItem.MockDropException = 'Drop failed'
            $mockItem.MockEnableException = 'Enable failed'

            $mockError = { $mockServer | Remove-SqlDscAuditSpecification -Name 'Logins' -Force } |
                Should-Throw -AllowNonTerminatingError

            $mockError.Exception.Message | Should-BeLikeString '*Drop failed*'
            $mockError.ErrorDetails.Message | Should-BeLikeString '*Drop failed*Enable failed*'
        }
    }
}
