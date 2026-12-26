[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscMailAccount' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
    }

    It 'Should get a Database Mail account' {
        $result = Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop'

        $result.Name | Should-Be $accountName
        Get-SqlDscMailAccount -ServerObject $server -Name ('Missing_' + $accountName) -ErrorAction 'Stop' | Should-BeNull
    }

    AfterAll {
        if ($accountName)
        {
            $items = $server.Mail.Accounts
            $items.Refresh()
            $item = $items.get_Item($accountName)

            if ($null -ne $item)
            {
                $item.Drop()
            }
        }
    }
}
