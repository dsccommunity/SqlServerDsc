[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Remove-SqlDscMailProfile' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
    }

    It 'Should remove a Database Mail profile' {
        Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
            Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'

        Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' | Should-BeNull
    }

    AfterAll {
        if ($profileName)
        {
            $items = $server.Mail.Profiles
            $items.Refresh()
            $item = $items.get_Item($profileName)

            if ($null -ne $item)
            {
                $item.Drop()
            }
        }
    }
}
