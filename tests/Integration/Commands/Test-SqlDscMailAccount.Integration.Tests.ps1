[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscMailAccount' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
    }

    It 'Should test for a Database Mail account' {
        $server | Test-SqlDscMailAccount -Name $accountName -ErrorAction 'Stop' | Should-BeTrue
        $server | Test-SqlDscMailAccount -Name ('Missing_' + $accountName) -ErrorAction 'Stop' | Should-BeFalse
    }

    AfterAll {
        if ($accountName)
        {
            Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
        }
    }
}
