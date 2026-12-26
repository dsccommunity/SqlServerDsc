[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailConfiguration'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailConfiguration'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailConfiguration_Verbose_Config'
                Expected          = @{
                    LoggingLevel   = 'Verbose'
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailConfiguration_Extended_Config'
                Expected          = @{
                    LoggingLevel   = 'Extended'
                }
            }
        )
    }

    BeforeAll {
        Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $initialLevel = Get-SqlDscMailConfiguration -ServerObject $server -ErrorAction 'Stop'
        Set-SqlDscMailConfiguration -ServerObject $server -LoggingLevel Normal -Force -ErrorAction 'Stop'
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
                        }
                    )
                }
                OutputPath        = $TestDrive
                ErrorAction       = 'Stop'
            }

            $null = & $ConfigurationName @configurationParameters
            $null = Start-DscConfiguration -Path $TestDrive -ComputerName localhost -Wait -Force -ErrorAction 'Stop'
            Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'

            $result = Get-DscConfiguration -ErrorAction 'Stop' |
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlDatabaseMailConfiguration]MailSettings' }

            $result.InstanceName | Should-Be 'DSCSQLTEST'

            foreach ($property in $Expected.Keys)
            {
                $result.$property | Should-Be $Expected[$property]
            }
        }
    }

    AfterAll {
        if ($initialLevel)
        {
            Set-SqlDscMailConfiguration -ServerObject $server -LoggingLevel $initialLevel -Force -ErrorAction 'Stop'
        }
    }
}
