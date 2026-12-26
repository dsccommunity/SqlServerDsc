[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Disable-SqlDscAgentMail' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
        $agent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
        $initialProfile = $agent.DatabaseMailProfile
        $initialType = $agent.AgentMailType
        Set-SqlDscAgentMail -ServerObject $server -ProfileName $profileName -Force -ErrorAction 'Stop'
    }

    It 'Should disable Database Mail for SQL Server Agent' {
        Disable-SqlDscAgentMail -ServerObject $server -Force -ErrorAction 'Stop'

        $result = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
        $result.AgentMailType | Should-Be 'SqlAgentMail'
        Test-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' | Should-BeTrue
    }

    AfterAll {
        try
        {
            if ($null -ne $initialType)
            {
                $agent.AgentMailType = $initialType
                $agent.DatabaseMailProfile = [System.String] $initialProfile
                $agent.Alter()
            }
        }
        finally
        {
            if ($profileName)
            {
                Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                    Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
            }
        }
    }
}
