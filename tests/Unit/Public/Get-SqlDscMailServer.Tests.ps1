[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscMailServer' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-SqlDscMailServer').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscMailServer'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MailAccount] <MailAccount> [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscMailServer'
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscMailServer').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('Microsoft.SqlServer.Management.Smo.Mail.MailServer') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
        }

        It 'Should return the account endpoint' {
            $mockAccount | Get-SqlDscMailServer | Should-BeSame $mockEndpoint
        }

        It 'Should reject a missing endpoint' {
            $mockAccount.MailServers.Clear()

            $null = { $mockAccount | Get-SqlDscMailServer -ErrorAction Stop } | Should-Throw -FullyQualifiedErrorId 'GSDMS0001,*'
        }
    }
}
