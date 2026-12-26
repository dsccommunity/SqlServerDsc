[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-SqlDscMailProfile' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Test-SqlDscMailProfile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Test-SqlDscMailProfile'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [<CommonParameters>]'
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
            MockCommandName                = 'Test-SqlDscMailProfile'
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
        $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscMailProfile').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockProfile = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Operations')
            $mockProfile.Create()
        }

        It 'Should respect each instance collation in one pipeline' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockItem = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockOther.Mail, 'Operations')
            $mockItem.Create()
            $mockOther.Mail.Profiles.NameComparer = [System.StringComparer]::OrdinalIgnoreCase

            $mockResult = @($mockServer, $mockOther | Test-SqlDscMailProfile -Name 'operations')

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-BeFalse
            $mockResult[1] | Should-BeTrue
        }

        It 'Should report a failed read' {
            $mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

            $null = { $mockServer | Test-SqlDscMailProfile -Name 'Operations' -ErrorAction Stop } | Should-Throw -ExceptionMessage '*Read failed*'
        }

        It 'Should return false after reporting the error and continue' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockOther.Mail.Profiles.MockRefreshException = 'Read failed'

            $mockResult = @($mockOther, $mockServer | Test-SqlDscMailProfile -Name 'Operations' -ErrorAction Continue 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1] | Should-BeFalse
            $mockResult[2] | Should-BeTrue
        }
    }
}
