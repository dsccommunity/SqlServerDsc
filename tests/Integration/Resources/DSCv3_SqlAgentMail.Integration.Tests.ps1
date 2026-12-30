[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlAgentMail'
}

BeforeAll {
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
    $script:dscModuleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlAgentMail'

    # Restore only services that this suite starts, in reverse dependency order.
    $script:startedServices = @()
    foreach ($serviceName in @('MSSQLSERVER', 'SQLSERVERAGENT', 'SQLAgent$DSCSQLTEST'))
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
                Filter  = @{ ProfileName = ' ' }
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
                }
                ExpectedBefore    = @{
                    _exist         = $false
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

            if ($ExpectedBefore._exist)
            {
                Set-SqlDscAgentMail -ServerObject $server -ProfileName $profileName -Force -ErrorAction 'Stop'
            }

            $desired = @{
                instanceName = 'DSCSQLTEST'
                serverName   = Get-ComputerName
                profileName  = $profileName
                credential   = @{
                    username = 'SqlAdmin'
                    password = $credential.GetNetworkCredential().Password
                }
            } + $DesiredProperties

            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should return the initial state before <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, _exist
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName

            foreach ($property in $ExpectedBefore.Keys)
            {
                $result.actualState.$property | Should-Be $ExpectedBefore[$property]
            }
        }

        It 'Should detect drift before <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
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
                $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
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
                            name       = 'Remove SqlAgentMail'
                            type       = 'SqlServerDsc/SqlAgentMail'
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

            $summary = $result.afterState | Select-Object -Property InstanceName, ProfileName, _exist
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.afterState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.afterState.ProfileName | Should-Be $profileName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.afterState.$property | Should-Be $DesiredProperties[$property]
            }
        }

        It 'Should report compliance after <Scenario>' {
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource test --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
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
            $result = $desiredJson | dsc --trace-level trace --trace-format json resource get --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
                Select-MockDscOutput |
                ConvertFrom-Json -ErrorAction 'Stop'

            $dscExitCode = $LASTEXITCODE

            if ($dscExitCode -ne 0)
            {
                throw ('DSC executable failed with exit code {0}.' -f $dscExitCode)
            }

            $summary = $result.actualState | Select-Object -Property InstanceName, ProfileName, _exist
            Write-Verbose -Message ($summary | ConvertTo-Json -Compress) -Verbose

            $result.actualState.InstanceName | Should-Be 'DSCSQLTEST'
            $result.actualState.ProfileName | Should-Be $profileName

            foreach ($property in $DesiredProperties.Keys)
            {
                $result.actualState.$property | Should-Be $DesiredProperties[$property]
            }

            if (-not $desired._exist)
            {
                Test-SqlDscMailProfile -ServerObject $server -Name $profileName -ErrorAction 'Stop' | Should-BeTrue
                $currentAgent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
                $currentAgent.AgentMailType.ToString() | Should-Be 'SqlAgentMail'
                ([System.String]::IsNullOrEmpty($currentAgent.DatabaseMailProfile)) | Should-BeTrue

                # Reapply removal after an administrator selects another profile.
                Set-SqlDscAgentMail -ServerObject $server -ProfileName $otherProfile -Force -ErrorAction 'Stop'
                $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $exitCode = $LASTEXITCODE
                $exitCode | Should-Be 0
                $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
                $result.afterState.ProfileName | Should-Be $profileName
                $result.afterState._exist | Should-BeFalse
                $currentAgent = Get-SqlDscAgentMail -ServerObject $server -ErrorAction 'Stop'
                $currentAgent.AgentMailType.ToString() | Should-Be 'DatabaseMail'
                $currentAgent.DatabaseMailProfile | Should-Be $otherProfile
            }
        }

        if ($Scenario -eq 'Create')
        {
            It 'Should reject an export filter with <Reason>' -ForEach $invalidFilters {
                $inputJson = (@{ InstanceName = $desired.InstanceName } + $Filter) | ConvertTo-Json -Compress
                $PSNativeCommandUseErrorActionPreference = $false
                $diagnostic = $inputJson | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlAgentMail --file - 2>&1 |
                    Select-MockDscOutput -DiagnosticLevel 'ERROR'
                $exitCode = $LASTEXITCODE
                $exitCode | Should-NotBe 0
                ($diagnostic -join ' ').Contains($ErrorId) | Should-BeTrue
            }

            It 'Should export all local instances with only the CI connection credential' {
                $connection = @{ credential = $desired.Credential } | ConvertTo-Json -Compress
                $outputJson = $connection | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $matchesForInstance = @($document.resources | Where-Object -FilterScript {
                    $_.properties.InstanceName -eq $desired.InstanceName -and
                        $_.properties.ProfileName -eq $desired.ProfileName
                })

                $matchesForInstance.Count | Should-Be 1
                $settings = $matchesForInstance[0].properties
                foreach ($entry in $document.resources)
                {
                    $entry.type | Should-Be 'SqlServerDsc/SqlAgentMail'
                    $entry.properties._exist | Should-BeTrue
                    ($entry.properties.PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                    ($null -eq $entry.properties.Credential) | Should-BeTrue
                    $entry.properties.Port | Should-BeNull
                    ([System.String]::IsNullOrEmpty($entry.properties.Protocol)) | Should-BeTrue
                }

                foreach ($property in $DesiredProperties.Keys)
                {
                    $settings.$property | Should-Be $DesiredProperties[$property]
                }
            }

            It 'Should exclude the active profile when the filter names a different profile' {
                $filter = @{
                    InstanceName = $desired.InstanceName
                    Credential   = $desired.Credential
                    ProfileName  = $otherProfile
                }

                $export = Invoke-MockDscResourceExport -ResourceName 'SqlServerDsc/SqlAgentMail' -Filter $filter -ErrorAction 'Stop'

                if ($export.IsIncompleteGet)
                {
                    Set-ItResult -Skipped -Because 'The PowerShell adapter fails on empty exports (https://github.com/PowerShell/DSC/issues/1954).'
                }

                $export.ExitCode | Should-Be 0
                $document = $export.StandardOutput | ConvertFrom-Json -ErrorAction 'Stop'
                ($document.resources -is [System.Array]) | Should-BeTrue
                $document.resources.Count | Should-Be 0
            }

            It 'Should export only the requested resource and leave credentials empty' {
                $filter = @{
                    InstanceName = $desired.InstanceName
                    Credential   = $desired.Credential
                    ProfileName  = $desired.ProfileName
                } | ConvertTo-Json -Compress

                $outputJson = $filter | dsc --trace-level trace --trace-format json resource export --resource SqlServerDsc/SqlAgentMail --output-format json --file - 2>&1 |
                    Select-MockDscOutput
                $dscExitCode = $LASTEXITCODE

                if ($dscExitCode -ne 0)
                {
                    throw ('DSC export failed with exit code {0}.' -f $dscExitCode)
                }

                $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
                $document.resources.Count | Should-Be 1
                $document.resources[0].type | Should-Be 'SqlServerDsc/SqlAgentMail'
                $settings = $document.resources[0].properties
                $settings.InstanceName | Should-Be $desired.InstanceName
                $settings.ProfileName | Should-Be $desired.ProfileName
                $settings._exist | Should-BeTrue
                ($settings.PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
                ($null -eq $settings.Credential) | Should-BeTrue
                $settings.Port | Should-BeNull
                ([System.String]::IsNullOrEmpty($settings.Protocol)) | Should-BeTrue

                foreach ($property in $DesiredProperties.Keys)
                {
                    $settings.$property | Should-Be $DesiredProperties[$property]
                }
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
