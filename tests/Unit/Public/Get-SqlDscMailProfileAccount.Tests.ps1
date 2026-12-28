[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscMailProfileAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-SqlDscMailProfileAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscMailProfileAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-ProfileName] <string>] [[-AccountName] <string>] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscMailProfileAccount'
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
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscMailProfileAccount').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Data.DataRow') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
            $mockProfile.AddAccount('Alerts', 1)
        }

        It 'Should select the link by account ID' {
            $mockResult = $mockServer | Get-SqlDscMailProfileAccount -ProfileName Operations -AccountName Alerts

            $mockResult.SequenceNumber | Should-Be 1
        }

        It 'Should list both profiles that share the same account' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Backup')
            $mockOther.Create()
            $mockOther.AddAccount('Alerts', 0)

            $mockResult = @($mockServer | Get-SqlDscMailProfileAccount)

            Should-BeCollection -Actual $mockResult.MailProfileName -Expected @('Operations', 'Backup') -IgnoreOrder
            $mockResult[1].MailAccountName | Should-Be 'Alerts'
            $mockResult[1].SequenceNumber | Should-Be 0
        }

        It 'Should exclude other accounts in the same profile' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Other')
            $mockOther.Create()
            $mockProfile.AddAccount('Other', 2)

            $mockResult = @($mockServer | Get-SqlDscMailProfileAccount -AccountName Alerts)

            $mockResult.Count | Should-Be 1
            $mockResult[0].MailAccountName | Should-Be 'Alerts'
        }

        It 'Should propagate a failed account lookup' {
            $mockServer.Mail.Accounts.MockRefreshException = 'Read failed'

            $null = { Get-SqlDscMailProfileAccount -ServerObject $mockServer -ErrorAction 'Stop' } | Should-Throw
        }
    }
}
