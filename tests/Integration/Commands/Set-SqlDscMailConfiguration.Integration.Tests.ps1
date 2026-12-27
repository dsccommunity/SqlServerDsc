[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscMailConfiguration' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $initialLevel = $server.Mail.ConfigurationValues['LoggingLevel'].Value
    }

    It 'Should set the Database Mail logging level' {
        foreach ($level in @('Normal', 'Extended', 'Verbose'))
        {
            Set-SqlDscMailConfiguration -ServerObject $server -LoggingLevel $level -Force -ErrorAction 'Stop'
            Get-SqlDscMailConfiguration -ServerObject $server -ErrorAction 'Stop' | Should-Be $level
        }
    }

    AfterAll {
        if ($initialLevel)
        {
            $setting = $server.Mail.ConfigurationValues['LoggingLevel']
            $setting.Value = $initialLevel
            $setting.Alter()
        }
    }
}
