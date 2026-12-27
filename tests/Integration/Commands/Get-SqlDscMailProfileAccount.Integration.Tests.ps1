[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscMailProfileAccount' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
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

    It 'Should read a Database Mail profile account' {
        $result = Get-SqlDscMailProfileAccount @link
        $result.SequenceNumber | Should-Be 1
    }

    It 'Should list the linked account and its profile' {
        $result = @($server | Get-SqlDscMailProfileAccount -ProfileName $profileName -ErrorAction 'Stop')

        $result.Count | Should-Be 1
        $result[0].MailProfileName | Should-Be $profileName
        $result[0].MailAccountName | Should-Be $accountName
    }

    AfterAll {
        try
        {
            if ($link)
            {
                $mailProfile = Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop'

                if ($mailProfile.EnumAccounts().Rows.Count)
                {
                    $mailProfile.RemoveAccount($accountName)
                }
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
