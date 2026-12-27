[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailProfileAccount' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
        $link = @{
            ServerObject = $server
            ProfileName  = $profileName
            AccountName  = $accountName
            ErrorAction  = 'Stop'
        }
        Add-SqlDscMailProfileAccount @link -SequenceNumber 1 -Force
    }

    It 'Should change the order of a Database Mail profile account' {
        Set-SqlDscMailProfileAccount @link -SequenceNumber 2 -Force

        $result = Get-SqlDscMailProfileAccount @link
        $result.SequenceNumber | Should-Be 2
    }

    AfterAll {
        try
        {
            if ($link -and (Get-SqlDscMailProfileAccount @link))
            {
                Remove-SqlDscMailProfileAccount @link -Force
            }
        }
        finally
        {
            try
            {
                if ($profileName)
                {
                    Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                        Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
                }
            }
            finally
            {
                if ($accountName)
                {
                    Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                        Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
                }
            }
        }
    }
}
