[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscMailAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-SqlDscMailAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscMailAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [[-Name] <string>] [<CommonParameters>]'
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
            MockCommandName                = 'Get-SqlDscMailAccount'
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
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscMailAccount').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('Microsoft.SqlServer.Management.Smo.Mail.MailAccount') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
        }

        It 'Should respect each instance collation in one pipeline' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockItem = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockOther.Mail, 'Alerts')
            $mockItem.Create()
            $mockOther.Mail.Accounts.NameComparer = [System.StringComparer]::OrdinalIgnoreCase

            $mockResult = @($mockServer, $mockOther | Get-SqlDscMailAccount -Name 'alerts')

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockItem
        }

        It 'Should report a failed read' {
            $mockServer.Mail.Accounts.MockRefreshException = 'Read failed'

            $null = { $mockServer | Get-SqlDscMailAccount -Name 'Alerts' -ErrorAction Stop } | Should-Throw -ExceptionMessage '*Read failed*'
        }

        It 'Should list all objects' {
            $mockResult = $mockServer | Get-SqlDscMailAccount

            $mockResult.Name | Should-Be 'Alerts'
        }
    }
}
