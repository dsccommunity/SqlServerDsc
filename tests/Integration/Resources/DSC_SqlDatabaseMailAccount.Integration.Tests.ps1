[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailAccount_Create_Config'
                InitiallyPresent  = $false
                Expected          = @{
                    _exist         = $true
                    EmailAddress   = 'alerts@example.org'
                    MailServerName = 'smtp.example.org'
                    EnableSsl      = $true
                    TcpPort        = 587
                    Authentication = 'Windows'
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailAccount_Basic_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist         = $true
                    Authentication = 'Basic'
                    SmtpUserName   = 'sender'
                    EnableSsl      = $true
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailAccount_Update_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist         = $true
                    DisplayName    = 'Team'
                    Authentication = 'Anonymous'
                    TcpPort        = 25
                    EnableSsl      = $false
                }
            }
            @{
                ConfigurationName = 'DSC_SqlDatabaseMailAccount_Remove_Config'
                InitiallyPresent  = $true
                Expected          = @{
                    _exist         = $false
                }
            }
        )
    }

    Context 'When the LCM applies <ConfigurationName>' -ForEach $stages {
        BeforeAll {
            Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
            $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
            $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
            $smtpPassword = ConvertTo-SecureString -String ([System.Guid]::NewGuid().ToString()) -AsPlainText -Force
            $smtpCredential = [System.Management.Automation.PSCredential]::new('sender', $smtpPassword)
            $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')

            if ($InitiallyPresent)
            {
                $accountParameters = @{
                    ServerObject   = $server
                    Name           = $accountName
                    EmailAddress   = 'alerts@example.org'
                    MailServerName = 'smtp.example.org'
                    Authentication = 'Windows'
                    TcpPort        = 587
                    EnableSsl      = $true
                    Force          = $true
                    ErrorAction    = 'Stop'
                }

                New-SqlDscMailAccount @accountParameters
            }
        }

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
                            AccountName     = $accountName
                            SmtpCredential  = $smtpCredential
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
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlDatabaseMailAccount]MailSettings' }

            $result.InstanceName | Should-Be 'DSCSQLTEST'
            $result.AccountName | Should-Be $accountName

            foreach ($property in $Expected.Keys)
            {
                $result.$property | Should-Be $Expected[$property]
            }

            if (-not $Expected._exist)
            {
                Test-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' | Should-BeFalse
            }
        }

        AfterAll {
            $cleanupErrors = @()

            foreach ($name in @($accountName) | Where-Object -FilterScript { $_ })
            {
                try
                {
                    Get-SqlDscMailAccount -ServerObject $server -Name $name -ErrorAction 'Stop' |
                        Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
                }
                catch
                {
                    $cleanupErrors += $_
                }
            }

            try
            {
                if ($server)
                {
                    Disconnect-SqlDscDatabaseEngine -ServerObject $server -Force -ErrorAction 'Stop'
                }
            }
            catch
            {
                $cleanupErrors += $_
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
