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
                ExpectedGroups    = @('FailedLoginGroup', 'BackupRestoreGroup')
                ExpectedEnabled   = $true
            }
            @{
                Stage             = 'Partial'
                InitialEnsure     = 'Present'
                DesiredProperties = @{
                    Ensure              = 'Present'
                    ActionGroupsInclude = @('SuccessfulLoginGroup')
                    ActionGroupsExclude = @('FailedLoginGroup')
                }
                ExpectedGroups    = @('SuccessfulLoginGroup', 'BackupRestoreGroup')
                ExpectedEnabled   = $true
            }
            @{
                Stage             = 'Replace'
                InitialEnsure     = 'Present'
                DesiredProperties = @{
                    Ensure       = 'Present'
                    ActionGroups = @('AuditChangeGroup')
                    Enabled      = $false
                }
                ExpectedGroups    = @('AuditChangeGroup')
                ExpectedEnabled   = $false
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

            $result.actualState.Name | Should-Be $script:fixtureName
            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.Ensure | Should-Be $InitialEnsure

            if ($InitialEnsure -eq 'Present')
            {
                $result.actualState.AuditName | Should-Be $script:fixtureAuditName
            }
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

            $result.afterState.Name | Should-Be $script:fixtureName
            $result.afterState.Ensure | Should-Be $desired.Ensure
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

        It 'Should read back the resulting membership after <Stage>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlAuditSpecification --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property Name, Ensure, AuditName, ActionGroups, Enabled
            Write-Verbose -Message ($summary | ConvertTo-Json -Depth 5) -Verbose

            $result.actualState.Name | Should-Be $script:fixtureName
            $result.actualState.Ensure | Should-Be $desired.Ensure

            if ($desired.Ensure -eq 'Present')
            {
                $result.actualState.AuditName | Should-Be $script:fixtureAuditName
                $result.actualState.Enabled | Should-Be $ExpectedEnabled
                Should-BeCollection -Actual $result.actualState.ActionGroups -Expected $ExpectedGroups -IgnoreOrder
            }
        }
    }
}
