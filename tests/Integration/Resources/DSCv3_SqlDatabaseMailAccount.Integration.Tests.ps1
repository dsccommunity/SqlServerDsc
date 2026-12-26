[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'
}

BeforeAll {
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $scenarios = @(
            @{
                Scenario          = 'Create'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    EmailAddress   = 'alerts@example.org'
                    MailServerName = 'smtp.example.org'
                    EnableSsl      = $true
                    TcpPort        = 587
                    Authentication = 'Windows'
                }
                ExpectedBefore    = @{
                    Ensure         = 'Absent'
                }
            }
            @{
                Scenario          = 'Basic'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    Authentication = 'Basic'
                    EnableSsl      = $true
                }
                ExpectedBefore    = @{
                    Authentication = 'Windows'
                }
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    DisplayName    = 'Team'
                    Authentication = 'Anonymous'
                    TcpPort        = 25
                    EnableSsl      = $false
                }
                ExpectedBefore    = @{
                    Ensure         = 'Present'
                }
            }
            @{
                Scenario          = 'Remove'
                DesiredProperties = @{
                    Ensure         = 'Absent'
                }
                ExpectedBefore    = @{
                    Ensure         = 'Present'
                }
            }
        )
    }

    BeforeAll {
        Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
        $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
        $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
    }

    Context 'When DSC v3 applies <Scenario>' -ForEach $scenarios {
        BeforeAll {
            $desired = @{
                InstanceName = 'DSCSQLTEST'
                ServerName   = Get-ComputerName
                AccountName  = $accountName
                Credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            if ($desired.Authentication -eq 'Basic')
            {
                $desired.SmtpCredential = @{
                    username = 'sender'
                    password = [System.Guid]::NewGuid().ToString()
                }
            }

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should return the initial state before <Scenario>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, AccountName, Ensure, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.AccountName | Should-Be $accountName

            foreach ($property in $ExpectedBefore.Keys)
            {
                $result.actualState.$property | Should-Be $ExpectedBefore[$property]
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeFalse
        }

        It 'Should apply <Scenario> in one set operation' {
            $result = dsc --trace-level info resource set --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property InstanceName, AccountName, Ensure, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.afterState.AccountName | Should-Be $accountName

            if ($desired.Authentication -eq 'Basic')
            {
                $result.afterState.SmtpUserName | Should-Be 'sender'
                $result.afterState.SmtpCredential | Should-BeNull
            }

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.afterState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = dsc --trace-level info resource test --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            Write-Verbose -Message "DSC reported inDesiredState = $($result.inDesiredState)" -Verbose

            $result.inDesiredState | Should-BeTrue
        }

        It 'Should return the desired settings after <Scenario>' {
            $result = dsc --trace-level info resource get --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --input $desiredJson |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, AccountName, Ensure, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.AccountName | Should-Be $accountName

            if ($desired.Authentication -eq 'Basic')
            {
                $result.actualState.SmtpUserName | Should-Be 'sender'
                $result.actualState.SmtpCredential | Should-BeNull
            }

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.actualState.$property | Should-Be $DesiredProperties[$property]
            }
        }
    }

    AfterAll {
        if ($accountName)
        {
            Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
        }
    }
}
