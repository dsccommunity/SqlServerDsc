[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscMailAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Set-SqlDscMailAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscMailAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MailAccount] <MailAccount> [[-EmailAddress] <string>] [[-DisplayName] <string>] [[-ReplyToAddress] <string>] [[-Description] <string>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscMailAccount'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('MailAccount')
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscMailAccount').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
        }

        It 'Should apply the requested change' {
            $mockAccount | Set-SqlDscMailAccount -Description Alerts -DisplayName Operator -EmailAddress sender@example.org -ReplyToAddress reply@example.org -Force

            $mockAccount.Description | Should-Be 'Alerts'
            $mockAccount.DisplayName | Should-Be 'Operator'
            $mockAccount.EmailAddress | Should-Be 'sender@example.org'
            $mockAccount.ReplyToAddress | Should-Be 'reply@example.org'
            $mockAccount.AlterCount | Should-Be 1
            $mockEndpoint.NoCredentialChange | Should-BeTrue
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockAccount | Set-SqlDscMailAccount -Description Alerts -DisplayName Operator -EmailAddress sender@example.org -ReplyToAddress reply@example.org -Force -WhatIf

            $mockAccount.AlterCount | Should-Be 0
        }
    }
}
