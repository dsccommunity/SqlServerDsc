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
                Expected          = @{
                    UsesFixtureAudit = $true
                    ActionGroups     = @('FailedLoginGroup', 'BackupRestoreGroup')
                    Enabled          = $true
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Partial_Config'
                Expected          = @{
                    ActionGroupsInclude = @('SuccessfulLoginGroup')
                    ActionGroupsExclude = @('FailedLoginGroup')
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Replace_Config'
                Expected          = @{
                    ActionGroups = @('AuditChangeGroup')
                    Enabled      = $false
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Remove_Config'
                Expected          = @{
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

    Context 'When the LCM applies <ConfigurationName>' -ForEach $stages {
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
                            SpecificationName = $script:fixtureName
                            AuditName         = $script:fixtureAuditName
                            Credential        = $script:fixtureCredential
                        }
                    )
                }
                OutputPath        = $TestDrive
                ErrorAction       = 'Stop'
            }

            $null = & $ConfigurationName @configurationParameters
            $null = Start-DscConfiguration -Path $TestDrive -ComputerName localhost -Wait -Force -ErrorAction 'Stop'
            Test-DscConfiguration -ErrorAction 'Stop' | Should-BeTrue

            $result = Get-DscConfiguration -ErrorAction 'Stop' |
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlAuditSpecification]LoginEvents' }

            $result.Name | Should-Be $script:fixtureName
            $result.InstanceName | Should-Be $configurationParameters.ConfigurationData.AllNodes[0].InstanceName

            if ($Expected.ContainsKey('Ensure'))
            {
                $result.Ensure | Should-Be $Expected.Ensure
            }

            if ($Expected['UsesFixtureAudit'])
            {
                $result.AuditName | Should-Be $script:fixtureAuditName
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
        }
    }
}
