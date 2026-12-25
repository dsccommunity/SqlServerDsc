[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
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

        $initialGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
        $specificationParameters = @{
            AuditName    = $auditName
            ActionGroups = $initialGroups
            Enabled      = $true
            Force        = $true
        }

        New-SqlDscAuditSpecification @lookup @specificationParameters
    }

    Context 'When the specification exists' {
        It 'Should read the audit and all groups by name' {
            $result = Get-SqlDscAuditSpecification @lookup

            $result.Name | Should-Be $specificationName
            $result.AuditName | Should-Be $auditName
            $result.Enabled | Should-BeTrue
            Should-BeCollection -Actual $result.ActionGroups -Expected $initialGroups -IgnoreOrder
        }

        It 'Should list the specification on the server' {
            $results = @($serverObject | Get-SqlDscAuditSpecification -ErrorAction 'Stop')

            $results.Name | Should-ContainCollection $specificationName
        }
    }

    Context 'When the name is missing' {
        It 'Should return no object' {
            $result = @($serverObject | Get-SqlDscAuditSpecification -Name "${specificationName}_Missing" -ErrorAction 'Stop')

            $result.Count | Should-Be 0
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
