[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'
}

BeforeAll {
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabaseMailAccount'

    # Restore only services that this suite starts, in reverse dependency order.
    $script:startedServices = @()
    foreach ($serviceName in @('MSSQLSERVER'))
    {
        $service = Get-Service -Name $serviceName -ErrorAction 'Stop'
        if ($service.Status -eq 'Stopped')
        {
            $script:startedServices = @($serviceName) + $script:startedServices
            Start-Service -Name $serviceName -ErrorAction 'Stop'
        }
    }
}

AfterAll {
    $cleanupErrors = @()
    foreach ($serviceName in $script:startedServices)
    {
        try
        {
            Stop-Service -Name $serviceName -Force -ErrorAction 'Stop'
        }
        catch
        {
            $cleanupErrors += $_
        }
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

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag @('Integration_SQL2022', 'Integration_SQL2025') {
    BeforeDiscovery {
        $invalidFilters = @(
            @{
                Reason  = 'a blank key'
                Filter  = @{ AccountName = ' ' }
                ErrorId = 'SRB0008'
            }
            @{
                Reason  = 'a request for absent objects'
                Filter  = @{ _exist = $false }
                ErrorId = 'SRB0009'
            }
        )

        $scenarios = @(
            @{
                Scenario          = 'Create'
                DesiredProperties = @{
                    _exist         = $true
                    EmailAddress   = 'alerts@example.org'
                    MailServerName = 'smtp.example.org'
                    EnableSsl      = $true
                    TcpPort        = 587
                    Authentication = 'Windows'
                }
                ExpectedBefore    = @{
                    _exist         = $false
                }
            }
            @{
                Scenario          = 'Basic'
                DesiredProperties = @{
                    _exist         = $true
                    Authentication = 'Basic'
                    EnableSsl      = $true
                }
                ExpectedBefore    = @{
                    _exist         = $true
                    Authentication = 'Windows'
                }
            }
            @{
                Scenario          = 'Update'
                DesiredProperties = @{
                    _exist         = $true
                    DisplayName    = 'Team'
                    Authentication = 'Anonymous'
                    TcpPort        = 25
                    EnableSsl      = $false
                }
                ExpectedBefore    = @{
                    _exist         = $true
                }
            }
            @{
                Scenario          = 'Remove'
                DesiredProperties = @{
                    _exist         = $false
                }
                ExpectedBefore    = @{
                    _exist         = $true
                }
            }
        )
    }

    Context 'When DSC v3 applies <Scenario>' -ForEach $scenarios {
        BeforeAll {
            Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
            $password = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            $credential = [System.Management.Automation.PSCredential]::new('SqlAdmin', $password)

            # Check both connections before export can use the default 600-second timeout.
            $defaultServer = Connect-SqlDscDatabaseEngine -InstanceName 'MSSQLSERVER' -Credential $credential -StatementTimeout 30 -ErrorAction 'Stop'
            Disconnect-SqlDscDatabaseEngine -ServerObject $defaultServer -Force -ErrorAction 'Stop'
            $server = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $credential -StatementTimeout 30 -ErrorAction 'Stop'
            $accountName = 'Account_{0}' -f [System.Guid]::NewGuid().ToString('N')

            $otherName = 'Other_{0}' -f [System.Guid]::NewGuid().ToString('N')
            New-SqlDscMailAccount -ServerObject $server -Name $otherName -EmailAddress other@example.org -MailServerName smtp.example.org -Force -ErrorAction 'Stop'

            if ($ExpectedBefore._exist)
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

            $desired = @{
                instanceName = 'DSCSQLTEST'
                serverName   = Get-ComputerName
                accountName  = $accountName
                credential   = @{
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
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, AccountName, _exist, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.AccountName | Should-Be $accountName

            foreach ($property in $ExpectedBefore.Keys)
            {
                $result.actualState.$property | Should-Be $ExpectedBefore[$property]
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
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
            if ($desired._exist)
            {
                $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $exitCode = $LASTEXITCODE
                $exitCode | Should-Be 0
                $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
            }
            else
            {
                $configuration = @{
                    '$schema' = 'https://aka.ms/dsc/schemas/v3/bundled/config/document.json'
                    resources = @(
                        @{
                            name       = 'Remove SqlDatabaseMailAccount'
                            type       = 'SqlServerDsc/SqlDatabaseMailAccount'
                            properties = $desired
                        }
                    )
                }

                $configurationJson = $configuration | ConvertTo-Json -Depth 6 -Compress
                $rawResult = $configurationJson | dsc --trace-level trace --trace-format json config set --file - --output-format json 2>&1 |
                    Select-MockDscOutput
                $exitCode = $LASTEXITCODE
                $exitCode | Should-Be 0
                $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
                $document.hadErrors | Should-BeFalse
                $document.results.Count | Should-Be 1
                $result = $document.results[0].result
            }

            $summary = $result.afterState | Select-Object -Property InstanceName, AccountName, _exist, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.afterState.AccountName | Should-Be $accountName

            if ($desired.Authentication -eq 'Basic')
            {
                ($result.afterState.SmtpUserName -eq 'sender') | Should-BeTrue
                ($null -eq $result.afterState.SmtpCredential) | Should-BeTrue
            }

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.afterState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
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
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, AccountName, _exist, EmailAddress, MailServerName, EnableSsl, TcpPort, Authentication, DisplayName
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.AccountName | Should-Be $accountName

            if ($desired.Authentication -eq 'Basic')
            {
                ($result.actualState.SmtpUserName -eq 'sender') | Should-BeTrue
                ($null -eq $result.actualState.SmtpCredential) | Should-BeTrue
            }

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.actualState.$property | Should-Be $DesiredProperties[$property]
            }

            if (-not $desired._exist)
            {
                Test-SqlDscMailAccount -ServerObject $server -Name $accountName -ErrorAction 'Stop' | Should-BeFalse
            }
        }

        if ($Scenario -eq 'Basic')
        {
            It 'Should reject an export filter with <Reason>' -ForEach $invalidFilters {
                $inputJson = (@{ InstanceName = $desired.InstanceName } + $Filter) | ConvertTo-Json -Compress
                $PSNativeCommandUseErrorActionPreference = $false
                $diagnostic = $inputJson | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlDatabaseMailAccount --file - 2>&1 |
                    Select-MockDscOutput -DiagnosticLevel 'ERROR'
                $exitCode = $LASTEXITCODE
                $exitCode | Should-NotBe 0
                ($diagnostic -join ' ').Contains($ErrorId) | Should-BeTrue
            }

            It 'Should export all local instances with only the CI connection credential' {
                $connection = @{ credential = $desired.Credential } | ConvertTo-Json -Compress
                $outputJson = $connection | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $matchesForInstance = @($document.resources | Where-Object -FilterScript {
                    $_.properties.InstanceName -eq $desired.InstanceName -and
                        $_.properties.AccountName -eq $desired.AccountName
                })

                $otherMatches = @($document.resources | Where-Object -FilterScript {
                    $_.properties.InstanceName -eq $desired.InstanceName -and
                        $_.properties.AccountName -eq $otherName
                })

                $otherMatches.Count | Should-Be 1
                $matchesForInstance.Count | Should-Be 1
                $settings = $matchesForInstance[0].properties
                foreach ($entry in $document.resources)
                {
                    $entry.type | Should-Be 'SqlServerDsc/SqlDatabaseMailAccount'
                    $entry.properties._exist | Should-BeTrue
                    ($entry.properties.PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                    ($null -eq $entry.properties.Credential) | Should-BeTrue
                    $entry.properties.Port | Should-BeNull
                    ([System.String]::IsNullOrEmpty($entry.properties.Protocol)) | Should-BeTrue
                    ($null -eq $entry.properties.SmtpCredential) | Should-BeTrue
                    ([System.String]::IsNullOrEmpty($entry.properties.SmtpUserName)) | Should-BeTrue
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
                    AccountName  = $desired.AccountName
                } | ConvertTo-Json -Compress

                $outputJson = $filter | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlDatabaseMailAccount --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $document.resources.Count | Should-Be 1
                $document.resources[0].type | Should-Be 'SqlServerDsc/SqlDatabaseMailAccount'
                $settings = $document.resources[0].properties
                $settings.InstanceName | Should-Be $desired.InstanceName
                $settings.AccountName | Should-Be $desired.AccountName
                $settings._exist | Should-BeTrue
                ($settings.PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                ($null -eq $settings.Credential) | Should-BeTrue
                $settings.Port | Should-BeNull
                ([System.String]::IsNullOrEmpty($settings.Protocol)) | Should-BeTrue
                ($null -eq $settings.SmtpCredential) | Should-BeTrue
                ([System.String]::IsNullOrEmpty($settings.SmtpUserName)) | Should-BeTrue

                foreach ($property in $DesiredProperties.Keys)
                {
                    $settings.$property | Should-Be $DesiredProperties[$property]
                }
            }
        }

        AfterAll {
            $cleanupErrors = @()

            foreach ($name in @($otherName, $accountName) | Where-Object -FilterScript { $_ })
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
