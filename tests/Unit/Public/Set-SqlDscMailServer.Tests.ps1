[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Set-SqlDscMailServer' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Set-SqlDscMailServer').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Set-SqlDscMailServer'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-MailAccount] <MailAccount> [[-MailServerName] <string>] [[-TcpPort] <int>] [[-Authentication] <string>] [[-SmtpCredential] <pscredential>] [-EnableSsl] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
            MockCommandName                = 'Set-SqlDscMailServer'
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
        $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscMailServer').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the limits for TcpPort' {
        $mockValidateRange = (Get-Command -Name 'Set-SqlDscMailServer').Parameters['TcpPort'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be 1
        $mockValidateRange.MaxRange | Should-Be 65535
    }

    It 'Should declare the choices for Authentication' {
        $mockValidateSet = (Get-Command -Name 'Set-SqlDscMailServer').Parameters['Authentication'].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected @('Anonymous', 'Windows', 'Basic') -IgnoreOrder
    }

    Context 'When the SQL Server instance is available' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockAccount = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($mockServer.Mail, 'Alerts')
            $mockAccount.Create()
            $mockEndpoint = $mockAccount.MailServers[0]
            $mockEndpoint.EnableSsl = $true
        }

        It 'Should rotate a password even for the same user' {
            $mockEndpoint.UserName = 'sender'
            $mockCredential = [PSCredential]::new('sender', [System.Security.SecureString]::new())

            $mockAccount | Set-SqlDscMailServer -Authentication Basic -SmtpCredential $mockCredential -Force

            $mockEndpoint.SetAccountCount | Should-Be 1
            $mockEndpoint.NoCredentialChange | Should-BeFalse
            $mockEndpoint.AlterCount | Should-Be 0
        }

        It 'Should clear Basic credentials for Windows' {
            $mockEndpoint.UserName = 'sender'

            $mockAccount | Set-SqlDscMailServer -Authentication Windows -Force

            $mockEndpoint.UserName | Should-Be ''
            $mockEndpoint.UseDefaultCredentials | Should-BeTrue
            $mockEndpoint.SetPasswordCount | Should-Be 1
        }

        It 'Should clear Basic credentials for Anonymous' {
            $mockEndpoint.UserName = 'sender'

            $mockAccount | Set-SqlDscMailServer -Authentication Anonymous -Force

            $mockEndpoint.UserName | Should-Be ''
            $mockEndpoint.UseDefaultCredentials | Should-BeFalse
            $mockEndpoint.SetPasswordCount | Should-Be 1
        }

        It 'Should apply the requested change' {
            $mockAccount | Set-SqlDscMailServer -MailServerName smtp.example.org -TcpPort 2525 -EnableSsl:$false -Force

            $mockEndpoint.PreservedOnRename | Should-BeTrue
            $mockEndpoint.RenameCount | Should-Be 1
            $mockEndpoint.Port | Should-Be 2525
            $mockEndpoint.EnableSsl | Should-BeFalse
            $mockEndpoint.NoCredentialChange | Should-BeTrue
            $mockEndpoint.AlterCount | Should-Be 1
        }

        It 'Should skip the write with Force and WhatIf' {
            $mockAccount | Set-SqlDscMailServer -MailServerName smtp.example.org -TcpPort 2525 -EnableSsl:$false -Force -WhatIf

            $mockEndpoint.RenameCount | Should-Be 0
            $mockEndpoint.AlterCount | Should-Be 0
        }

        It 'Should reject Basic without a credential before writing' {
            $null = { $mockAccount | Set-SqlDscMailServer -MailServerName smtp.example.org -TcpPort 2525 -EnableSsl:$false -Authentication Basic -Force -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'SSDMS0001,*'

            $mockEndpoint.RenameCount | Should-Be 0
            $mockEndpoint.AlterCount | Should-Be 0
        }
    }
}
