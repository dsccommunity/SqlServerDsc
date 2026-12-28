[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Disconnect-SqlDscDatabaseEngine' -Tag 'Public' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Disconnect-SqlDscDatabaseEngine').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Disconnect-SqlDscDatabaseEngine'
            MockParameterSetName   = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[-ServerObject] <Server> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Disconnect-SqlDscDatabaseEngine'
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

    It 'Should have ConfirmImpact set to Medium' {
        $mockCmdletBinding = (Get-Command -Name 'Disconnect-SqlDscDatabaseEngine').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    Context 'When disconnecting using a server object' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'MockInstance'

            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' |
                Add-Member -MemberType 'ScriptMethod' -Name 'Disconnect' -Value {
                    $script:mockMethodDisconnectCallCount += 1
                } -PassThru -Force

            $mockServerObject.ConnectionContext = $mockConnectionContext
        }

        BeforeEach {
            $script:mockMethodDisconnectCallCount = 0
        }

        Context 'When using parameter Confirm with value $false' {
            It 'Should call the correct mock with the expected parameters' {
                $null = Disconnect-SqlDscDatabaseEngine -ServerObject $mockServerObject -Confirm:$false

                $mockMethodDisconnectCallCount | Should-Be 1
            }
        }

        Context 'When using parameter Force' {
            It 'Should call the correct mock with the expected parameters' {
                $null = Disconnect-SqlDscDatabaseEngine -ServerObject $mockServerObject -Force

                $mockMethodDisconnectCallCount | Should-Be 1
            }
        }

        Context 'When using parameter WhatIf' {
            It 'Should call the correct mock with the expected parameters' {
                $null = Disconnect-SqlDscDatabaseEngine -ServerObject $mockServerObject -WhatIf

                $mockMethodDisconnectCallCount | Should-Be 0
            }
        }

        Context 'When passing parameter ServerObject over the pipeline' {
            It 'Should call the correct mock with the expected parameters' {
                $null = $mockServerObject | Disconnect-SqlDscDatabaseEngine -Force

                $mockMethodDisconnectCallCount | Should-Be 1
            }
        }
    }
}
