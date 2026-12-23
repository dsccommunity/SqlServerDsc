[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Enable-SqlDscAudit' -Tag 'Public' {
    Context 'When the named audit is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Audit]::new($mockServerWithObject, 'Sales')
            $mockServerWithoutObject | Add-Member -NotePropertyName Audits -NotePropertyValue @{}
            $mockServerWithObject | Add-Member -NotePropertyName Audits -NotePropertyValue @{ Sales = $mockObject }
            $mockObject.UserData = 0
            $mockObject | Add-Member -MemberType ScriptMethod -Name Enable -Value { $this.UserData++ }
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Audit_Missing }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscAudit -Name 'Sales' -Force
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDA0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.UserData | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing audit error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Enable-SqlDscAudit -Name 'Sales' -Force -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDA0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.UserData | Should-Be 0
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
            $null = { Enable-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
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
