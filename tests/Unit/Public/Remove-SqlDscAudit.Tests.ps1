[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscAudit' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockFirstServer, 'Sales')
            $mockThirdAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockThirdServer, 'Sales')

            foreach ($mockAudit in @($mockFirstAudit, $mockThirdAudit))
            {
                Add-Member -InputObject $mockAudit -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockAudit -MemberType ScriptMethod -Name DropIfExists -Force -Value {
                    $this.MockWrites++
                }
            }

            Mock -CommandName Get-SqlDscAudit -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstAudit
                }

                return $mockThirdAudit
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Remove-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Times 3 -Scope It
            $mockFirstAudit.MockWrites | Should-Be 1
            $mockThirdAudit.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $null = {
                $mockServers | Remove-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Stop'
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscAudit -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstAudit.MockWrites | Should-Be 1
            $mockThirdAudit.MockWrites | Should-Be 0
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
            $null = { Remove-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Remove-SqlDscAudit').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Remove-SqlDscAudit'
            MockParameterSetName   = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Remove-SqlDscAudit'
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
            MockCommandName                = 'Remove-SqlDscAudit'
            MockParameterSetName           = 'ServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'Remove-SqlDscAudit'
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
        $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscAudit').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When removing an audit by ServerObject' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            Mock -CommandName Get-SqlDscAudit -MockWith {
                return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                    $mockServerObject,
                    'Log1'
                ) |
                    Add-Member -MemberType 'ScriptMethod' -Name 'DropIfExists' -Value {
                        $script:mockMethodDropIfExistsCallCount += 1
                    } -PassThru -Force
            }

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
            }
        }

        BeforeEach {
            $script:mockMethodDropIfExistsCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -Confirm:$false @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -Force @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -WhatIf @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockServerObject | Remove-SqlDscAudit -Name 'Log1' -Force

                $mockMethodDropIfExistsCallCount | Should-Be 1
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
                Add-Member -MemberType 'ScriptMethod' -Name 'DropIfExists' -Value {
                    $script:mockMethodDropIfExistsCallCount += 1
                } -PassThru -Force

            $mockDefaultParameters = @{
                AuditObject = $mockAuditObject
            }
        }

        BeforeEach {
            $script:mockMethodDropIfExistsCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -Confirm:$false @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -Force @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the mocked method and have correct values in the object' {
                Remove-SqlDscAudit -WhatIf @mockDefaultParameters

                $mockMethodDropIfExistsCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the mocked method and have correct values in the object' {
                $mockAuditObject | Remove-SqlDscAudit -Force

                $mockMethodDropIfExistsCallCount | Should-Be 1
            }
        }
    }
}
