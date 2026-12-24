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
                Ensure            = 'Present'
                Groups            = @('FailedLoginGroup', 'BackupRestoreGroup')
                Enabled           = $true
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Partial_Config'
                Ensure            = 'Present'
                Groups            = @('SuccessfulLoginGroup', 'BackupRestoreGroup')
                Enabled           = $true
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Replace_Config'
                Ensure            = 'Present'
                Groups            = @('AuditChangeGroup')
                Enabled           = $false
            }
            @{
                ConfigurationName = 'DSC_SqlAuditSpecification_Remove_Config'
                Ensure            = 'Absent'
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

        It 'Should converge after one application and report the expected groups' {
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
            $result.Ensure | Should-Be $Ensure

            if ($Ensure -eq 'Present')
            {
                $result.AuditName | Should-Be $script:fixtureAuditName
                $result.Enabled | Should-Be $Enabled
                Should-BeCollection -Actual $result.ActionGroups -Expected $Groups -IgnoreOrder
            }
        }
    }
}
