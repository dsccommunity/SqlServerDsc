[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Remove-SqlDscMailAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Remove-SqlDscMailAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Remove-SqlDscMailAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MailAccount] <MailAccount> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Remove-SqlDscMailAccount'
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
        $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscMailAccount').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
        }

        It 'Should protect a linked account even with Force' {
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
            $mockProfile.AddAccount('Alerts', 1)

            $null = { $mockAccount | Remove-SqlDscMailAccount -Force -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'RSDMA0001,*'

            $mockAccount.DropCount | Should-Be 0
        }

        It 'Should apply the requested change' {
            $mockAccount | Remove-SqlDscMailAccount -Force

            $mockAccount.DropCount | Should-Be 1
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockAccount | Remove-SqlDscMailAccount -Force -WhatIf

            $mockAccount.DropCount | Should-Be 0
        }
    }
}
