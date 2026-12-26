[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $auditObject = $null
        $serverObject = $null

        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'

        $specificationName = 'Spec_{0}' -f [System.Guid]::NewGuid().ToString('N')
        $auditName = 'Audit_{0}' -f $specificationName
        $auditParameters = @{
            ServerObject = $serverObject
            Name         = $auditName
            LogType      = 'ApplicationLog'
            PassThru     = $true
            Force        = $true
            ErrorAction  = 'Stop'
        }

        $auditObject = New-SqlDscAudit @auditParameters

        $lookup = @{
            ServerObject = $serverObject
            Name         = $specificationName
            ErrorAction  = 'Stop'
        }

        $specificationParameters = @{
            AuditName    = $auditName
            ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
            Enabled      = $true
            Force        = $true
        }

        New-SqlDscAuditSpecification @lookup @specificationParameters
    }

    Context 'When a server has one matching name' {
        It 'Should report presence' {
            Test-SqlDscAuditSpecification @lookup | Should-BeTrue
        }

        It 'Should report absence for an unknown name' {
            $result = $serverObject | Test-SqlDscAuditSpecification -Name "${specificationName}_Missing" -ErrorAction 'Stop'

            $result | Should-BeFalse
        }
    }

    AfterAll {
        $cleanupErrors = @()

        if ($auditObject)
        {
            try
            {
                Remove-SqlDscAuditSpecification @lookup -Force
            }
            catch
            {
                $cleanupErrors += $_
            }

            try
            {
                Remove-SqlDscAudit -AuditObject $auditObject -Force -ErrorAction 'Stop'
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        if ($serverObject)
        {
            try
            {
                Disconnect-SqlDscDatabaseEngine -ServerObject $serverObject -Force -ErrorAction 'Stop'
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        if ($cleanupErrors.Count -eq 1)
        {
            throw $cleanupErrors[0]
        }

        if ($cleanupErrors.Count -gt 1)
        {
            throw [System.AggregateException]::new([System.Exception[]] $cleanupErrors.Exception)
        }
    }
}
