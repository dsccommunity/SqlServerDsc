[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeEach {
        $auditObject = $null
        $otherAudit = $null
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
            Force        = $true
        }
    }

    Context 'When only selected groups change' {
        BeforeEach {
            New-SqlDscAuditSpecification @lookup @specificationParameters -Enabled $true
        }

        It 'Should preserve unrelated groups during a partial change' {
            $changes = @{
                ActionGroupsInclude = 'SuccessfulLoginGroup'
                ActionGroupsExclude = 'FailedLoginGroup'
            }

            Set-SqlDscAuditSpecification @lookup @changes -Force

            $result = Get-SqlDscAuditSpecification @lookup
            $result.Enabled | Should-BeTrue
            Should-BeCollection -Actual $result.ActionGroups -Expected @('SuccessfulLoginGroup', 'BackupRestoreGroup') -IgnoreOrder
        }
    }

    Context 'When the entire group list changes' {
        BeforeEach {
            New-SqlDscAuditSpecification @lookup @specificationParameters -Enabled $true
        }

        It 'Should replace all groups and disable the specification' {
            Set-SqlDscAuditSpecification @lookup -ActionGroups AuditChangeGroup -Enabled $false -Force

            $result = Get-SqlDscAuditSpecification @lookup
            $result.Enabled | Should-BeFalse
            Should-BeCollection -Actual $result.ActionGroups -Expected @('AuditChangeGroup')
        }
    }

    Context 'When a disabled specification changes audits' {
        BeforeEach {
            New-SqlDscAuditSpecification @lookup @specificationParameters -Enabled $false

            $otherName = "${auditName}_Other"
            $otherAuditParameters = @{
                ServerObject = $serverObject
                Name         = $otherName
                LogType      = 'ApplicationLog'
                Force        = $true
                PassThru     = $true
                ErrorAction  = 'Stop'
            }

            $otherAudit = New-SqlDscAudit @otherAuditParameters
        }

        It 'Should rebind and enable the specification in one call' {
            Set-SqlDscAuditSpecification @lookup -AuditName $otherName -Enabled $true -Force

            $result = Get-SqlDscAuditSpecification @lookup
            $result.AuditName | Should-Be $otherName
            $result.Enabled | Should-BeTrue
        }
    }

    AfterEach {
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

        if ($otherAudit)
        {
            try
            {
                Remove-SqlDscAudit -AuditObject $otherAudit -Force -ErrorAction 'Stop'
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
