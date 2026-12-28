[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'New-SqlDscMailAccount' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'New-SqlDscMailAccount').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'New-SqlDscMailAccount'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-ServerObject] <Server> [-Name] <string> [-EmailAddress] <string> [-MailServerName] <string> [[-DisplayName] <string>] [[-ReplyToAddress] <string>] [[-Description] <string>] [[-TcpPort] <int>] [[-Authentication] <string>] [[-SmtpCredential] <pscredential>] [-EnableSsl] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'New-SqlDscMailAccount'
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
        $mockCmdletBinding = (Get-Command -Name 'New-SqlDscMailAccount').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the limits for TcpPort' {
        $mockValidateRange = (Get-Command -Name 'New-SqlDscMailAccount').Parameters['TcpPort'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be 1
        $mockValidateRange.MaxRange | Should-Be 65535
    }

    It 'Should declare the choices for Authentication' {
        $mockValidateSet = (Get-Command -Name 'New-SqlDscMailAccount').Parameters['Authentication'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected @('Anonymous', 'Windows', 'Basic') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
        }

        It 'Should apply the requested change' {
            $mockServer | New-SqlDscMailAccount -Name Alerts -EmailAddress alerts@example.org -MailServerName smtp.example.org -EnableSsl -TcpPort 587 -Force

            $mockItem = $mockServer.Mail.Accounts[0]
            $mockItem.CreateCount | Should-Be 1
            $mockItem.EmailAddress | Should-Be 'alerts@example.org'
            $mockItem.MailServers[0].Name | Should-Be 'smtp.example.org'
            $mockItem.MailServers[0].EnableSsl | Should-BeTrue
            $mockItem.MailServers[0].Port | Should-Be 587
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockServer | New-SqlDscMailAccount -Name Alerts -EmailAddress alerts@example.org -MailServerName smtp.example.org -EnableSsl -TcpPort 587 -Force -WhatIf

            $mockServer.Mail.Accounts.Count | Should-Be 0
        }

        It 'Should reject Basic without a credential before writing' {
            $null = { $mockServer | New-SqlDscMailAccount -Name Alerts -EmailAddress alerts@example.org -MailServerName smtp.example.org -EnableSsl -TcpPort 587 -Authentication Basic -Force -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'NSDMA0001,*'

            $mockServer.Mail.Accounts.Count | Should-Be 0
        }
    }
}
