[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Remove-SqlDscMailProfile' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Remove-SqlDscMailProfile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Remove-SqlDscMailProfile'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MailProfile] <MailProfile> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Remove-SqlDscMailProfile'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('MailProfile')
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
        $mockCmdletBinding = (Get-Command -Name 'Remove-SqlDscMailProfile').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
        }

        It 'Should protect a linked profile even with Force' {
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockProfile.AddAccount('Alerts', 1)

            $null = { $mockProfile | Remove-SqlDscMailProfile -Force -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'RSDMP0001,*'

            $mockProfile.DropCount | Should-Be 0
        }

        It 'Should apply the requested change' {
            $mockProfile | Remove-SqlDscMailProfile -Force

            $mockProfile.DropCount | Should-Be 1
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockProfile | Remove-SqlDscMailProfile -Force -WhatIf

            $mockProfile.DropCount | Should-Be 0
        }
    }
}
