[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlAgentMail'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlAgentMail'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $stages = @(
            @{
                ConfigurationName = 'DSC_SqlAgentMail_Default_Config'
                InitiallyPresent  = $false
                Expected          = @{
                    _exist         = $true
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAgentMail_Create_Config'
                InitiallyPresent  = $false
                Expected          = @{
                    _exist         = $true
                }
            }
            @{
                ConfigurationName = 'DSC_SqlAgentMail_Remove_Config'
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

            $initialAgentXps = (Get-SqlDscConfigurationOption -ServerObject $server -Name 'Agent XPs' -ErrorAction 'Stop').RunValue

            if ($initialAgentXps -eq 0)
            {
                Set-SqlDscConfigurationOption -ServerObject $server -Name 'Agent XPs' -Value 1 -Force -ErrorAction 'Stop'
            }

            $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
            New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
            $agent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
            $initialProfile = $agent.DatabaseMailProfile
            $initialType = $agent.AgentMailType
            $otherProfile = 'Other_{0}' -f [System.Guid]::NewGuid().ToString('N')
            New-SqlDscMailProfile -ServerObject $server -Name $otherProfile -Force -ErrorAction 'Stop'

            if ($InitiallyPresent)
            {
                Set-SqlDscAgentMail -ServerObject $server -ProfileName $profileName -Force -ErrorAction 'Stop'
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
                Where-Object -FilterScript { $_.ResourceId -eq '[SqlAgentMail]MailSettings' }

            $result.InstanceName | Should-Be 'DSCSQLTEST'
            $result.ProfileName | Should-Be $profileName

            foreach ($property in $Expected.Keys)
            {
                $result.$property | Should-Be $Expected[$property]
            }

            if (-not $Expected._exist)
            {
                Test-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' | Should-BeTrue
                $currentAgent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
                $currentAgent.AgentMailType.ToString() | Should-Be 'SqlAgentMail'
                ([System.String]::IsNullOrEmpty($currentAgent.DatabaseMailProfile)) | Should-BeTrue

                # Reapply removal after an administrator selects another profile.
                Set-SqlDscAgentMail -ServerObject $server -ProfileName $otherProfile -Force -ErrorAction 'Stop'
                $null = Start-DscConfiguration -Path $TestDrive -ComputerName localhost -Wait -Force -ErrorAction 'Stop'
                Test-DscConfiguration -ErrorAction 'Stop' | Should-Be 'True'
                $currentAgent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
                $currentAgent.AgentMailType.ToString() | Should-Be 'DatabaseMail'
                $currentAgent.DatabaseMailProfile | Should-Be $otherProfile
            }
        }

        AfterAll {
            $cleanupErrors = @()

            try
            {
                if ($null -ne $initialType)
                {
                    $agent.AgentMailType = $initialType
                    $agent.DatabaseMailProfile = [System.String] $initialProfile
                    $agent.Alter()
                }
            }
            catch
            {
                $cleanupErrors += $_
            }

            try
            {
                if ($profileName)
                {
                    Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                        Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
                }
            }
            catch
            {
                $cleanupErrors += $_
            }

            try
            {
                if ($otherProfile)
                {
                    Get-SqlDscMailProfile -ServerObject $server -Name $otherProfile -ErrorAction 'Stop' |
                        Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
                }
            }
            catch
            {
                $cleanupErrors += $_
            }

            try
            {
                if ($initialAgentXps -eq 0)
                {
                    Set-SqlDscConfigurationOption -ServerObject $server -Name 'Agent XPs' -Value 0 -Force -ErrorAction 'Stop'
                }
            }
            catch
            {
                $cleanupErrors += $_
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
