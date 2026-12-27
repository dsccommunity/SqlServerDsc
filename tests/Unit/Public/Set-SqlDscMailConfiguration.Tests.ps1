[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscMailConfiguration' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Set-SqlDscMailConfiguration').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscMailConfiguration'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-LoggingLevel] <string> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscMailConfiguration'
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

    It 'Should declare the confirmation level' {
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscMailConfiguration').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the choices for LoggingLevel' {
        $mockValidateSet = (Get-Command -Name 'Set-SqlDscMailConfiguration').Parameters['LoggingLevel'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected @('Normal', 'Extended', 'Verbose') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockValue = $mockServer.Mail.ConfigurationValues[0]
        }

        It 'Should apply the requested change' {
            $mockServer | Set-SqlDscMailConfiguration -LoggingLevel Verbose -Force

            $mockValue.Value | Should-Be '3'
            $mockValue.AlterCount | Should-Be 1
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockServer | Set-SqlDscMailConfiguration -LoggingLevel Verbose -Force -WhatIf

            $mockValue.AlterCount | Should-Be 0
        }
    }
}
