[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscMailProfile' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-SqlDscMailProfile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscMailProfile'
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
            MockCommandName                = 'Get-SqlDscMailProfile'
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
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscMailProfile').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('Microsoft.SqlServer.Management.Smo.Mail.MailProfile') -IgnoreOrder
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

            $mockResult = @($mockServer, $mockOther | Get-SqlDscMailProfile -Name 'operations')

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockItem
        }

        It 'Should read grants for the public role and match them to each profile by ID' {
            $null = $mockProfile.Principals.Rows.Add(7, $true)
            $mockPublic = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Alerts')
            $mockPublic.Create()
            $mockPublic.AddPrincipal('public', $false)
            $mockDefault = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($mockServer.Mail, 'Reports')
            $mockDefault.Create()
            $mockDefault.AddPrincipal('public', $true)

            $mockResult = $mockServer | Get-SqlDscMailProfile

            $mockServer.ConnectionContext.MockLastQuery | Should-BeLikeString "*sysmail_help_principalprofile_sp @principal_name=N'public'*"
            ($mockResult | Where-Object -Property Name -EQ 'Operations').PublicAccess | Should-Be 'Private'
            ($mockResult | Where-Object -Property Name -EQ 'Alerts').PublicAccess | Should-Be 'Public'
            ($mockResult | Where-Object -Property Name -EQ 'Reports').PublicAccess | Should-Be 'Default'
        }

        It 'Should propagate a failed grant lookup instead of reporting private access' {
            $mockServer.ConnectionContext.MockExecuteWithResultsException = 'Grant lookup failed'

            $null = { $mockServer | Get-SqlDscMailProfile -Name 'Operations' -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*Grant lookup failed*'
        }

        It 'Should report a failed read' {
            $mockServer.Mail.Profiles.MockRefreshException = 'Read failed'

            $null = { $mockServer | Get-SqlDscMailProfile -Name 'Operations' -ErrorAction Stop } | Should-Throw -ExceptionMessage '*Read failed*'
        }

        It 'Should list all objects' {
            $mockResult = $mockServer | Get-SqlDscMailProfile

            $mockResult.Name | Should-Be 'Operations'
            $mockResult.PublicAccess | Should-Be 'Private'
        }
    }
}
