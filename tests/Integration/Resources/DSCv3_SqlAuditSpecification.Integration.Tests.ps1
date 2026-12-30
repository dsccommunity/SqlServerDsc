[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlAuditSpecification'
}

BeforeAll {
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlAuditSpecification'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                Stage             = 'Create'
                InitialEnsure     = 'Absent'
                DesiredProperties = @{
                    Ensure       = 'Present'
                    ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
                    Enabled      = $true
                }
            }
            @{
                Stage             = 'Partial'
                InitialEnsure     = 'Present'
                DesiredProperties = @{
                    Ensure              = 'Present'
                    ActionGroupsInclude = @('SuccessfulLoginGroup')
                    ActionGroupsExclude = @('FailedLoginGroup')
                }
            }
            @{
                Stage             = 'Replace'
                InitialEnsure     = 'Present'
                DesiredProperties = @{
                    Ensure       = 'Present'
                    ActionGroups = @('AuditChangeGroup')
                    Enabled      = $false
                }
            }
            @{
                Stage             = 'Remove'
                InitialEnsure     = 'Present'
                DesiredProperties = @{
                    Ensure = 'Absent'
                }
            }
        )
    }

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
    }

    Context 'When DSC v3 applies the <Stage> configuration' -ForEach $stages {
        BeforeAll {
            $desired = @{
                InstanceName = 'DSCSQLTEST'
                ServerName   = Get-ComputerName
                Name         = $specificationName
                Credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            # The fixture audit name is available only after discovery.
            if ($InitialEnsure -eq 'Absent' -and $desired.Ensure -eq 'Present')
            {
                $desired.AuditName = $auditName
            }

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should get the initial state before <Stage>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.InstanceName | Should-Be $desired.InstanceName
            $result.actualState.Ensure | Should-Be $InitialEnsure
        }

        It 'Should detect drift before <Stage>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }

        It 'Should apply <Stage> in one set operation' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property Name, Ensure, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.afterState.Name | Should-Be $desired.Name
            $result.afterState.InstanceName | Should-Be $desired.InstanceName
            $result.afterState.Ensure | Should-Be $desired.Ensure

            if ($desired.ContainsKey('AuditName'))
            {
                $result.afterState.AuditName | Should-Be $desired.AuditName
            }

            if ($desired.ContainsKey('Enabled'))
            {
                $result.afterState.Enabled | Should-Be $desired.Enabled
            }

            if ($desired.ContainsKey('ActionGroups'))
            {
                Should-BeCollection -Actual $result.afterState.ActionGroups -Expected $desired.ActionGroups -IgnoreOrder
            }

            foreach ($group in $desired['ActionGroupsInclude'])
            {
                $result.afterState.ActionGroups | Should-ContainCollection $group
            }

            foreach ($group in $desired['ActionGroupsExclude'])
            {
                $result.afterState.ActionGroups | Should-NotContainCollection $group
            }
        }

        It 'Should report compliance after <Stage>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }

        It 'Should read back the configured properties after <Stage>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.InstanceName | Should-Be $desired.InstanceName
            $result.actualState.Ensure | Should-Be $desired.Ensure

            if ($desired.ContainsKey('AuditName'))
            {
                $result.actualState.AuditName | Should-Be $desired.AuditName
            }

            if ($desired.ContainsKey('Enabled'))
            {
                $result.actualState.Enabled | Should-Be $desired.Enabled
            }

            if ($desired.ContainsKey('ActionGroups'))
            {
                Should-BeCollection -Actual $result.actualState.ActionGroups -Expected $desired.ActionGroups -IgnoreOrder
            }

            foreach ($group in $desired['ActionGroupsInclude'])
            {
                $result.actualState.ActionGroups | Should-ContainCollection $group
            }

            foreach ($group in $desired['ActionGroupsExclude'])
            {
                $result.actualState.ActionGroups | Should-NotContainCollection $group
            }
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
