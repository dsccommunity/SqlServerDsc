[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscAuditSpecification' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $script:auditsToRemove = @()
        $script:specificationNamesToRemove = @()
        $serverObject = $null

        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
    }

    Context 'When the audit is missing' {
        BeforeAll {
            $specificationName = 'Spec_{0}' -f [System.Guid]::NewGuid().ToString('N')
            $script:specificationNamesToRemove += $specificationName
            $lookup = @{
                ServerObject = $serverObject
                Name         = $specificationName
                ErrorAction  = 'Stop'
            }
        }

        It 'Should refuse to create a specification' {
            $missingAudit = 'Missing_{0}' -f $specificationName
            $null = { New-SqlDscAuditSpecification @lookup -AuditName $missingAudit -ActionGroups FailedLoginGroup -Force } |
                Should-Throw

            Test-SqlDscAuditSpecification @lookup | Should-BeFalse
        }
    }

    Context 'When the audit exists' {
        BeforeAll {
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

            $script:auditsToRemove += New-SqlDscAudit @auditParameters
            $script:specificationNamesToRemove += $specificationName
            $lookup = @{
                ServerObject = $serverObject
                Name         = $specificationName
                ErrorAction  = 'Stop'
            }
        }

        It 'Should create a disabled specification with both groups' {
            $groups = @('FailedLoginGroup', 'BackupRestoreGroup')
            New-SqlDscAuditSpecification @lookup -AuditName $auditName -ActionGroups $groups -Force

            $result = Get-SqlDscAuditSpecification @lookup
            $result.Enabled | Should-BeFalse
            Should-BeCollection -Actual $result.ActionGroups -Expected $groups -IgnoreOrder
        }
    }

    Context 'When the audit already has a specification' {
        BeforeAll {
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

            $script:auditsToRemove += New-SqlDscAudit @auditParameters
            $script:specificationNamesToRemove += $specificationName
            $parameters = @{
                ServerObject = $serverObject
                Name         = $specificationName
                AuditName    = $auditName
                ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
                Force        = $true
                ErrorAction  = 'Stop'
            }

            New-SqlDscAuditSpecification @parameters
        }

        It 'Should reject a second specification for the same audit' {
            $otherName = '{0}_Other' -f $specificationName
            $script:specificationNamesToRemove += $otherName
            $parameters = @{
                ServerObject = $serverObject
                Name         = $otherName
                AuditName    = $auditName
                ActionGroups = 'AuditChangeGroup'
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $failure = { New-SqlDscAuditSpecification @parameters } | Should-Throw
            $failure.FullyQualifiedErrorId | Should-BeLikeString 'NSDAS0004*'
        }
    }

    AfterAll {
        $cleanupErrors = @()

        foreach ($name in $script:specificationNamesToRemove)
        {
            try
            {
                Remove-SqlDscAuditSpecification -ServerObject $serverObject -Name $name -Force -ErrorAction 'Stop'
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        foreach ($audit in $script:auditsToRemove)
        {
            try
            {
                Remove-SqlDscAudit -AuditObject $audit -Force -ErrorAction 'Stop'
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
