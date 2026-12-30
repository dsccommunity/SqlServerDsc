[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfileAccount'
}

BeforeAll {
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabaseMailProfileAccount'

    # Installation stops the default instance, but unfiltered exports need both instances.
    Start-Service -Name 'MSSQLSERVER' -Verbose -ErrorAction 'Stop'
}

AfterAll {
    Stop-Service -Name 'MSSQLSERVER' -Force -Verbose -ErrorAction 'Stop'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $scenarios = @(
            @{
                Scenario          = 'Create'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    SequenceNumber = 1
                }
                ExpectedBefore    = @{
                    Ensure         = 'Absent'
                }
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    Ensure         = 'Present'
                    SequenceNumber = 2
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

        # Check both connections before export can use the default 600-second timeout.
        $defaultServer = Connect-SqlDscDatabaseEngine -InstanceName 'MSSQLSERVER' -Credential $credential -StatementTimeout 30 -ErrorAction 'Stop'
        Disconnect-SqlDscDatabaseEngine -ServerObject $defaultServer -Force -ErrorAction 'Stop'
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -StatementTimeout 30 -ErrorAction 'Stop'
        $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailAccount -ServerObject $server -Name $accountName -EmailAddress alerts@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'
        $profileName = 'Profile_{0}' -f [System.Guid]::NewGuid().ToString('N')
        New-SqlDscMailProfile -ServerObject $server -Name $profileName -Force -ErrorAction 'Stop'
        $link = @{
            ServerObject = $server
            ProfileName  = $profileName
            AccountName  = $accountName
            ErrorAction  = 'Stop'
        }
    }

    Context 'When DSC v3 applies <Scenario>' -ForEach $scenarios {
        BeforeAll {
            $desired = @{
                InstanceName = 'DSCSQLTEST'
                ServerName   = Get-ComputerName
                ProfileName  = $profileName
                AccountName  = $accountName
                Credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should return the initial state before <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, AccountName, Ensure, SequenceNumber
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName
            $result.actualState.AccountName | Should-Be $accountName

            foreach ($property in $ExpectedBefore.Keys)
            {
                $result.actualState.$property | Should-Be $ExpectedBefore[$property]
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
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

        It 'Should apply <Scenario> in one set operation' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.afterState | Select-Object -Property InstanceName, ProfileName, AccountName, Ensure, SequenceNumber
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.afterState.ProfileName | Should-Be $profileName
            $result.afterState.AccountName | Should-Be $accountName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.afterState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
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

        It 'Should return the desired settings after <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, AccountName, Ensure, SequenceNumber
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName
            $result.actualState.AccountName | Should-Be $accountName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.actualState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        if ($Scenario -eq 'Create')
        {
            It 'Should export all local instances with only the CI connection credential' {
                $connection = @{ credential = $desired.Credential } | ConvertTo-Json -Compress
                $outputJson = $connection | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $matchesForInstance = @($document.resources | Where-Object -FilterScript {
                    $_.properties.InstanceName -eq $desired.InstanceName -and
                        $_.properties.ProfileName -eq $desired.ProfileName -and
                        $_.properties.AccountName -eq $desired.AccountName
                })

                $matchesForInstance.Count | Should-Be 1
                $settings = $matchesForInstance[0].properties
                foreach ($entry in $document.resources)
                {
                    ($null -eq $entry.properties.Credential) | Should-BeTrue
                    $entry.properties.Port | Should-BeNull
                    ([System.String]::IsNullOrEmpty($entry.properties.Protocol)) | Should-BeTrue
                }

                foreach ($property in $DesiredProperties.Keys)
                {
                    $settings.$property | Should-Be $DesiredProperties[$property]
                }
            }

            It 'Should export only the requested resource and leave credentials empty' {
                $filter = @{
                    InstanceName = $desired.InstanceName
                    Credential   = $desired.Credential
                    ProfileName  = $desired.ProfileName
                    AccountName  = $desired.AccountName
                } | ConvertTo-Json -Compress

                $outputJson = $filter | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlDatabaseMailProfileAccount --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $document.resources.Count | Should-Be 1
                $document.resources[0].type | Should-Be 'SqlServerDsc/SqlDatabaseMailProfileAccount'
                $settings = $document.resources[0].properties
                $settings.InstanceName | Should-Be $desired.InstanceName
                $settings.ProfileName | Should-Be $desired.ProfileName
                $settings.AccountName | Should-Be $desired.AccountName
                ($null -eq $settings.Credential) | Should-BeTrue
                $settings.Port | Should-BeNull
                ([System.String]::IsNullOrEmpty($settings.Protocol)) | Should-BeTrue

                foreach ($property in $DesiredProperties.Keys)
                {
                    $settings.$property | Should-Be $DesiredProperties[$property]
                }
            }
        }
    }

    AfterAll {
        try
        {
            if ($link -and (Get-SqlDscMailProfileAccount @link))
            {
                Remove-SqlDscMailProfileAccount @link -Force
            }
        }
        finally
        {
            try
            {
                if ($profileName)
                {
                    Get-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' |
                        Remove-SqlDscMailProfile -Force -ErrorAction 'Stop'
                }
            }
            finally
            {
                if ($accountName)
                {
                    Get-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' |
                        Remove-SqlDscMailAccount -Force -ErrorAction 'Stop'
                }
            }
        }
    }
}
