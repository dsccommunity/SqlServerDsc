[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailServer' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
    }

    It 'Should update a Database Mail SMTP server' {
        $account = Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop'
        $smtpCredential = [PSCredential]::new('sender', (ConvertTo-SecureString -String ([guid]::NewGuid().ToString()) -AsPlainText -Force))
        $account | Set-SqlDscMailServer -Authentication Basic -SmtpCredential $smtpCredential -EnableSsl -Force -ErrorAction 'Stop'
        $account | Set-SqlDscMailServer -MailServerName smtp2.example.org -TcpPort 587 -Force -ErrorAction 'Stop'

        $result = $account | Get-SqlDscMailServer -ErrorAction 'Stop'
        $result.Name | Should-Be 'smtp2.example.org'
        $result.Port | Should-Be 587
        $result.EnableSsl | Should-BeTrue
        $result.UserName | Should-Be 'sender'

        $account | Set-SqlDscMailServer -Authentication Windows -Force -ErrorAction 'Stop'
        ($account | Get-SqlDscMailServer -ErrorAction 'Stop').UseDefaultCredentials | Should-BeTrue

        $account | Set-SqlDscMailServer -Authentication Anonymous -EnableSsl:$false -Force -ErrorAction 'Stop'
        $result = $account | Get-SqlDscMailServer -ErrorAction 'Stop'
        $result.UseDefaultCredentials | Should-BeFalse
        $result.EnableSsl | Should-BeFalse
        [System.String]::IsNullOrEmpty($result.UserName) | Should-BeTrue
    }

    AfterAll {
        if ($accountName)
        {
            Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
        }
    }
}
