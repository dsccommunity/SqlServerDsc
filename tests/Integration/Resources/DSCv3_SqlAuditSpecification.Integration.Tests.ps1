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
                InitiallyPresent  = $false
                DesiredProperties = @{
                    _exist       = $true
                    ActionGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
                    Enabled      = $true
                }
            }
            @{
                Stage             = 'Partial'
                InitiallyPresent  = $true
                DesiredProperties = @{
                    _exist              = $true
                    ActionGroupsInclude = @('SuccessfulLoginGroup')
                    ActionGroupsExclude = @('FailedLoginGroup')
                }
            }
            @{
                Stage             = 'Replace'
                InitiallyPresent  = $true
                DesiredProperties = @{
                    _exist       = $true
                    ActionGroups = @('AuditChangeGroup')
                    Enabled      = $false
                }
            }
            @{
                Stage             = 'Remove'
                InitiallyPresent  = $true
                DesiredProperties = @{
                    _exist = $false
                }
            }
        )
    }

    Context 'When DSC v3 applies the <Stage> configuration' -ForEach $stages {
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

            $desired = @{
                instanceName = 'DSCSQLTEST'
                serverName   = Get-ComputerName
                name         = $specificationName
                credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            # The fixture audit name is available only after discovery.
            if (-not $InitiallyPresent -and $desired._exist)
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

            $summary = $result.actualState | Select-Object -Property Name, _exist, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.InstanceName | Should-Be $desired.InstanceName
            if ($InitiallyPresent)
            {
                $result.actualState._exist | Should-BeTrue
            }
            else
            {
                $result.actualState._exist | Should-BeFalse
            }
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
            if ($desired._exist)
            {
                $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlAuditSpecification --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $exitCode = $LASTEXITCODE
                $exitCode | Should-Be 0
                $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
            }
            else
            {
                $configuration = @{
                    '$schema' = 'https://aka.ms/dsc/schemas/v3/bundled/config/document.json'
                    resources = @(
                        @{
                            name       = 'Remove SqlAuditSpecification'
                            type       = 'SqlServerDsc/SqlAuditSpecification'
                            properties = $desired
                        }
                    )
                }

                $configurationJson = $configuration | ConvertTo-Json -Depth 6 -Compress
                $rawResult = $configurationJson | dsc --trace-level trace --trace-format json config set --file - --output-format json 2>&1 |
                    Select-MockDscOutput
                $exitCode = $LASTEXITCODE
                $exitCode | Should-Be 0
                $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
                $document.hadErrors | Should-BeFalse
                $document.results.Count | Should-Be 1
                $result = $document.results[0].result
            }

            $summary = $result.afterState | Select-Object -Property Name, _exist, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.afterState.Name | Should-Be $desired.Name
            $result.afterState.InstanceName | Should-Be $desired.InstanceName
            if ($desired._exist)
            {
                $result.afterState._exist | Should-BeTrue
            }
            else
            {
                $result.afterState._exist | Should-BeFalse
            }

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

            $summary = $result.actualState | Select-Object -Property Name, _exist, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.actualState.Name | Should-Be $desired.Name
            $result.actualState.InstanceName | Should-Be $desired.InstanceName
            if ($desired._exist)
            {
                $result.actualState._exist | Should-BeTrue
            }
            else
            {
                $result.actualState._exist | Should-BeFalse
            }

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

            if (-not $desired._exist)
            {
                Get-SqlDscAuditSpecification -ServerObject $serverObject -Name $specificationName -ErrorAction 'Stop' |
                    Should-BeNull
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
