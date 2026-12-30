[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlAuditSpecification'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlAuditSpecification'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Create_Config'
                InitiallyPresent  = $false
                Expected          = @{
                    _exist = $true
                    UsesFixtureAudit = $true
                    ActionGroups     = @('FailedLoginGroup', 'BackupRestoreGroup')
                    Enabled          = $true
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Partial_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist = $true
                    ActionGroupsInclude = @('SuccessfulLoginGroup')
                    ActionGroupsExclude = @('FailedLoginGroup')
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Replace_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist = $true
                    ActionGroups = @('AuditChangeGroup')
                    Enabled      = $false
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Remove_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist = $false
                }
            }
        )
    }

    Context 'When the LCM applies <ConfigurationName>' -ForEach $stages {
        BeforeAll {
            $auditObject = $null
            $serverObject = $null
            Import-Module -Name SqlServerDsc -ErrorAction 'Stop'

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

            if ($InitiallyPresent)
            {
                $specificationParameters = @{
                    ServerObject = $serverObject
                    Name         = $specificationName
                    AuditName    = $auditName
                    ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
                    Enabled      = $true
                    Force        = $true
                    ErrorAction  = 'Stop'
                }

                New-SqlDscAuditSpecification @specificationParameters
            }
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should converge after one application and report the configured properties' {
            $configurationParameters = @{
                ConfigurationData = @{
                    AllNodes = @(
                        @{
                            NodeName          = 'localhost'
                            CertificateFile   = $env:DscPublicCertificatePath
                            InstanceName      = 'DSCSQLTEST'
                            SpecificationName = $specificationName
                            AuditName         = $auditName
                            Credential        = $credential
                        }
                    )
                }
                OutputPath        = $TestDrive
                ErrorAction       = 'Stop'
            }

            $null = & $ConfigurationName @configurationParameters
            $null = Start-DscConfiguration -Path $TestDrive -ComputerName localhost -Wait -Force -ErrorAction 'Stop'
            Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

            # Apply the same MOF again to check that the LCM keeps the desired state.
            $null = Start-DscConfiguration -Path $TestDrive -ComputerName localhost -Wait -Force -ErrorAction 'Stop'
            Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

            $result = Get-DscConfiguration -ErrorAction 'Stop' |
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlAuditSpecification]LoginEvents' }

            $result.Name | Should-Be $specificationName
            $result.InstanceName | Should-Be $configurationParameters.ConfigurationData.AllNodes[0].InstanceName

            if ($Expected._exist)
            {
                $result._exist | Should-BeTrue
            }
            else
            {
                $result._exist | Should-BeFalse
            }

            if ($Expected['UsesFixtureAudit'])
            {
                $result.AuditName | Should-Be $auditName
            }

            if ($Expected.ContainsKey('Enabled'))
            {
                $result.Enabled | Should-Be $Expected.Enabled
            }

            if ($Expected.ContainsKey('ActionGroups'))
            {
                Should-BeCollection -Actual $result.ActionGroups -Expected $Expected.ActionGroups -IgnoreOrder
            }

            foreach ($group in $Expected['ActionGroupsInclude'])
            {
                $result.ActionGroups | Should-ContainCollection $group
            }

            foreach ($group in $Expected['ActionGroupsExclude'])
            {
                $result.ActionGroups | Should-NotContainCollection $group
            }

            if (-not $Expected._exist)
            {
                $currentSpecification = Get-SqlDscAuditSpecification -ServerObject $serverObject -Name $specificationName -ErrorAction 'Stop'
                $currentSpecification | Should-BeNull
                $audit = Get-SqlDscAudit -ServerObject $serverObject -Name $auditName -Refresh -ErrorAction 'Stop'
                $audit.Guid | Should-Be $auditObject.Guid
            }
        }

        AfterAll {
            $cleanupErrors = @()

            if ($auditObject)
            {
                try
                {
                    Remove-SqlDscAuditSpecification -ServerObject $serverObject -Name $specificationName -Force -ErrorAction 'Stop'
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
}
