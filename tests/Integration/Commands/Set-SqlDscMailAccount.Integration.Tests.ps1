[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailAccount' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
    }

    It 'Should update a Database Mail sender' {
        $account = Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop'
        $account | Set-SqlDscMailAccount -DisplayName Alerts -Description Team -Force -ErrorAction 'Stop'

        $result = Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop'
        $result.DisplayName | Should-Be 'Alerts'
        $result.Description | Should-Be 'Team'
        $result.EmailAddress | Should-Be 'alerts@example.org'
    }

    AfterAll {
        if ($accountName)
        {
            Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
        }
    }
}
