[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscMailProfileAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Set-SqlDscMailProfileAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscMailProfileAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-ProfileName] <string> [-AccountName] <string> [-SequenceNumber] <int> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscMailProfileAccount'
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscMailProfileAccount').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the limits for SequenceNumber' {
        $mockValidateRange = (Get-Command -Name 'Set-SqlDscMailProfileAccount').Parameters['SequenceNumber'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be 0
        $mockValidateRange.MaxRange | Should-Be 2147483647
    }

    Context 'When the SQL Server instance is available' {
        BeforeAll {
            Mock -CommandName Invoke-SqlDscQuery
        }

        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
            $mockProfile.AddAccount('Alerts', 1)
        }

        It 'Should apply the requested change' {
            $mockServer | Set-SqlDscMailProfileAccount -ProfileName Operations -AccountName Alerts -SequenceNumber 2 -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Times 1 -Scope It -ParameterFilter {
                $DatabaseName -eq 'msdb' -and $Query -like '*@profile_id=1, @account_id=1, @sequence_number=2'
            }
            $mockProfile.RemoveAccountCount | Should-Be 0
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockServer | Set-SqlDscMailProfileAccount -ProfileName Operations -AccountName Alerts -SequenceNumber 2 -Force -WhatIf

            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }
    }
}
