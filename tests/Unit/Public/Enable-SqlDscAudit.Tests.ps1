[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Enable-SqlDscAudit' -Tag 'Public' {
    Context 'When the named audit is missing on the first server' {
        It 'Should enable the audit on the second server once' {
            $mockServerWithoutAudit = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithoutAudit | Add-Member -NotePropertyName Audits -NotePropertyValue @{}
            $mockServerWithAudit = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServerWithAudit, 'Sales')
            $mockServerWithAudit | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockAudit }
            $mockAudit.UserData = 0
            $mockAudit | Add-Member -MemberType ScriptMethod -Name Enable -Value { $this.UserData++ }

            $null = @($mockServerWithoutAudit, $mockServerWithAudit) |
                Enable-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Continue' 2>$null

            $mockAudit.UserData | Should-Be 1
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'ServerObject'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'AuditObject'
            MockExpectedParameters = '-AuditObject <Audit> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Enable-SqlDscAudit').ParameterSets |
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
