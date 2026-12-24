[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Enable-SqlDscAudit' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockFirstServer, 'Sales')
            $mockFirstServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockFirstAudit }
            $mockThirdAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockThirdServer, 'Sales')
            $mockThirdServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockThirdAudit }
            $mockSecondServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{}

            foreach ($mockAudit in @($mockFirstAudit, $mockThirdAudit))
            {
                Add-Member -InputObject $mockAudit -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockAudit -MemberType ScriptMethod -Name Enable -Force -Value {
                    $this.MockWrites++
                }
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Enable-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].TargetObject | Should-Be 'Sales'
            $mockFirstAudit.MockWrites | Should-Be 1
            $mockThirdAudit.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockError = {
                $mockServers | Enable-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw

            $mockError.TargetObject | Should-Be 'Sales'
            $mockFirstAudit.MockWrites | Should-Be 1
            $mockThirdAudit.MockWrites | Should-Be 0
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Enable-SqlDscAudit').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Enable-SqlDscAudit'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Enable-SqlDscAudit'
            MockParameterSetName   = 'AuditObject'
            MockExpectedParameters = '-AuditObject <Audit> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Enable-SqlDscAudit'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Enable-SqlDscAudit'
            MockParameterSetName           = 'AuditObject'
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
        $mockCmdletBinding = (Get-Command -Name 'Enable-SqlDscAudit').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When enabling an audit by ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            Mock -CommandName Get-SqlDscAudit -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $mockServerObject,
                    'Log1'
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'Enable' -Value {
                        $script:mockMethodEnableCallCount += 1
                    } -PassThru -Force
            }

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
            }
        }

        BeforeEach {
            $script:mockMethodEnableCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -Confirm:$false @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -Force @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -WhatIf @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | Enable-SqlDscAudit -Name 'Log1' -Force

                $mockMethodEnableCallCount | Should-Be 1
            }
        }
    }

    Context 'When removing an audit by AuditObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockAuditObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                $mockServerObject,
                'Log1'
            ) |
                Add-Member -MemberType 'ScriptMethod' -Name 'Enable' -Value {
                    $script:mockMethodEnableCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
            }
        }

        BeforeEach {
            $script:mockMethodEnableCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -Confirm:$false @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -Force @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Enable-SqlDscAudit -WhatIf @mockDefaultParameters

                $mockMethodEnableCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockAuditObject | Enable-SqlDscAudit -Force

                $mockMethodEnableCallCount | Should-Be 1
            }
        }
    }
}
