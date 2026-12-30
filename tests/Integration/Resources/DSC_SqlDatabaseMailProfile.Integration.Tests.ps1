[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfile'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfile'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailProfile_Create_Config'
                Expected          = @{
                    _exist         = $true
                    Description    = 'Alerts'
                    PublicAccess   = 'Public'
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailProfile_Update_Config'
                Expected          = @{
                    _exist         = $true
                    Description    = 'Operations'
                    PublicAccess   = 'Private'
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailProfile_Remove_Config'
                Expected          = @{
                    _exist         = $false
                }
            }
        )
    }

    BeforeAll {
        Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
    }

    Context 'When the LCM applies <ConfigurationName>' -ForEach $stages {
        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should converge in one application and return the configured settings' {
            $configurationParameters = @{
                ConfigurationData = @{
                    AllNodes = @(
                        @{
                            NodeName        = 'localhost'
                            CertificateFile = $env:DscPublicCertificatePath
                            InstanceName    = 'DSCSQLTEST'
                            Credential      = $credential
                            ProfileName     = $profileName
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
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlDatabaseMailProfile]MailSettings' }

            $result.InstanceName | Should-Be 'DSCSQLTEST'
            $result.ProfileName | Should-Be $profileName

            foreach ($property in $Expected.Keys)
            {
                $result.$property | Should-Be $Expected[$property]
            }

            if (-not $Expected._exist)
            {
                Test-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' | Should-BeFalse
            }
        }
    }

    AfterAll {
        if ($profileName)
        {
            Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
        }
    }
}
