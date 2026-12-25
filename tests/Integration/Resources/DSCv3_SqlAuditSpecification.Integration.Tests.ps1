[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlAuditSpecification'
}

BeforeAll {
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
        . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"
    }

    AfterAll {
        . $script:removeAuditFixture
    }

    Context 'When DSC v3 applies the <Stage> configuration' -ForEach $stages {
        BeforeAll {
            $desired = @{
                InstanceName = 'DSCSQLTEST'
                ServerName   = Get-ComputerName
                Name         = $script:fixtureName
                Credential   = @{
                    username = 'SqlAdmin'
                    password = $script:fixtureCredential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            # The fixture audit name is available only after discovery.
            if ($InitialEnsure -eq 'Absent' -and $desired.Ensure -eq 'Present')
            {
                $desired.AuditName = $script:fixtureAuditName
            }

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should get the initial state before <Stage>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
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
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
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
            $result = dsc --trace-level info resource set --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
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
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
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
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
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
}
