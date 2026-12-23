[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscAudit' -Tag 'Public' {
    Context 'When the Audits collection cannot refresh' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockServer | Add-Member -NotePropertyName Audits -NotePropertyValue @{}
            $mockServer.Audits | Add-Member -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw 'Refresh failed'
            }
        }

        It 'Should stop before using stale metadata' {
            $null = { Get-SqlDscAudit -ServerObject $mockServer -Name 'Sales' -Refresh } |
                Should-Throw -ExceptionMessage '*Refresh failed*'
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <string>] [-Refresh] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Get-SqlDscAudit').ParameterSets |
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

    Context 'When no audit exist' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Audits' -Value {
                    return @{}
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
            }
        }

        Context 'When specifying to throw on error' {
            BeforeAll {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Audit_Missing
                }
            }

            It 'Should throw the correct error' {
                $null = { Get-SqlDscAudit @mockDefaultParameters -ErrorAction 'Stop' } |
                    Should-Throw -ExceptionMessage ($mockErrorMessage -f 'Log1')
            }
        }

        Context 'When ignoring the error' {
            It 'Should not throw an exception and return $null' {
                Get-SqlDscAudit @mockDefaultParameters -ErrorAction 'SilentlyContinue' |
                    Should-BeFalsy
            }
        }
    }

    Context 'When getting a specific audit' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockServerObject = $mockServerObject |
                Add-Member -MemberType 'ScriptProperty' -Name 'Audits' -Value {
                    return @{
                        'Log1' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                            $mockServerObject,
                            'Log1'
                        )
                    }
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name = 'Log1'
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscAudit @mockDefaultParameters

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Audit'
            $result.Name | Should-Be 'Log1'
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should return the correct values' {
                $result = $mockServerObject | Get-SqlDscAudit -Name 'Log1'

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Audit'
                $result.Name | Should-Be 'Log1'
            }
        }
    }

    Context 'When getting all current audits' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockServerObject = $mockServerObject |
                Add-Member -MemberType 'ScriptProperty' -Name 'Audits' -Value {
                    return @(
                        (
                            New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                                $mockServerObject,
                                'Log1'
                            )
                        ),
                        (
                            New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Audit' -ArgumentList @(
                                $mockServerObject,
                                'Log2'
                            )
                        )
                    )
                } -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
            }
        }

        It 'Should return the correct values' {
            $result = Get-SqlDscAudit @mockDefaultParameters

            $result | Should-HaveType 'System.Object[]'
            $result | Should-BeCollection -Count 2
            $result[0] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Audit'
            $result[1] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Audit'
            $result.Name | Should-ContainCollection 'Log1'
            $result.Name | Should-ContainCollection 'Log2'
        }
    }
}
