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
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Refresh failed*'
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscAudit').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscAudit'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <string>] [-Refresh] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscAudit'
            MockParameterSetName           = '__AllParameterSets'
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscAudit').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Audit[]')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When the named audit is missing' {
        BeforeAll {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new() |
                Add-Member -MemberType 'NoteProperty' -Name 'Audits' -Value @{} -PassThru -Force

            $mockDefaultParameters = @{
                ServerObject = $mockServerObject
                Name         = 'Log1'
            }
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Audit_Missing
            }
        }

        It 'Should emit zero objects and report the missing audit with ErrorAction SilentlyContinue' {
            $result = @(
                Get-SqlDscAudit @mockDefaultParameters -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors
            )

            $result.Count | Should-Be 0
            $lookupErrors.Count | Should-Be 1
            $lookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDA0001,Get-SqlDscAudit'
            $lookupErrors[0].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $lookupErrors[0].TargetObject | Should-Be 'Log1'
        }

        It 'Should throw the missing audit error with ErrorAction Stop' {
            $caughtError = { Get-SqlDscAudit @mockDefaultParameters -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage ($mockErrorMessage -f 'Log1')

            $caughtError.FullyQualifiedErrorId | Should-Be 'GSDA0001,Get-SqlDscAudit'
            $caughtError.CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $caughtError.TargetObject | Should-Be 'Log1'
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

        Context 'When the pipeline contains a missing audit followed by an existing audit' {
            BeforeAll {
                $mockEmptyServer = [Microsoft.SqlServer.Management.Smo.Server]::new() |
                    Add-Member -MemberType 'NoteProperty' -Name 'Audits' -Value @{} -PassThru -Force
            }

            It 'Should send only the existing audit to the downstream command' {
                $result = @(
                    @($mockEmptyServer, $mockServerObject) |
                        Get-SqlDscAudit -Name 'Log1' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors |
                        ForEach-Object -Process { [PSCustomObject] @{ InputObject = $_ } }
                )

                $result.Count | Should-Be 1
                $result[0].InputObject | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Audit'
                $result[0].InputObject.Name | Should-Be 'Log1'
                $lookupErrors.Count | Should-Be 1
                $lookupErrors[0].FullyQualifiedErrorId | Should-Be 'GSDA0001,Get-SqlDscAudit'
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
