[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailProfile' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
    }

    It 'Should update a Database Mail profile' {
        Set-SqlDscMailProfile -ServerObject $server -Name $profileName -PublicAccess Public -Description Team -Force -ErrorAction 'Stop'

        $result = Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop'
        $result.PublicAccess | Should-Be 'Public'
        $result.Description | Should-Be 'Team'

        Set-SqlDscMailProfile -ServerObject $server -Name $profileName -PublicAccess Private -Force -ErrorAction 'Stop'
        (Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop').PublicAccess | Should-Be 'Private'
    }

    AfterAll {
        if ($profileName)
        {
            Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
        }
    }
}
