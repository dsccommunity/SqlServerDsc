[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }

    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlRS'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '..\..\TestHelpers\CommonTestHelper.psm1')

    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlRS'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    <#
        This is used in both the configuration file and in this script file
        to run the correct tests depending of what version of SQL Server is
        being tested in the current job.
    #>
    if (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2022')
    {
        $script:sqlVersion = '160'
    }
    elseif (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2019')
    {
        $script:sqlVersion = '150'
    }
    elseif (Test-ContinuousIntegrationTaskCategory -Category 'Integration_SQL2017')
    {
        $script:sqlVersion = '140'
    }
    else
    {
        $script:sqlVersion = '130'
    }

    Write-Verbose -Message ('Running integration tests for SSRS version {0}' -f $script:sqlVersion) -Verbose

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName)_Default.config.ps1"
    . $configFile
}

AfterAll {
    Restore-TestEnvironment -TestEnvironment $script:testEnvironment

    Get-Module -Name 'CommonTestHelper' -All | Remove-Module -Force
}

# TODO: SQL Server 2022 has been disabled due to unknown issue with the resource SqlRS. See issue #2009.
Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType @('SqlServer', 'ReportingServices'))) {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"

        # Allow time for RunAs profile cleanup after the LCM becomes idle (issue #2532).
        $runAsProfileDelaySeconds = 1
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_CreateDependencies_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_ConfigureReportingServices_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                    -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseServerName | Should-Be $ConfigurationData.AllNodes.DatabaseServerName
            $resourceCurrentState.DatabaseInstanceName | Should-Be $ConfigurationData.AllNodes.DatabaseInstanceName
            $resourceCurrentState.IsInitialized | Should-BeTrue
            $resourceCurrentState.UseSsl | Should-BeFalse
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }

        It 'Should be able to access the ReportServer site without any error' {
            if ($script:sqlVersion -in @('140', '150', '160'))
            {
                # SSRS 2017 and 2019 do not support multiple instances
                $reportServerUri = 'http://{0}/ReportServer' -f $env:COMPUTERNAME
            }
            else
            {
                $reportServerUri = 'http://{0}/ReportServer_{1}' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes.InstanceName
            }

            # Retry logic to wait for ReportServer to be ready (up to 2 minutes)
            $maxRetries = 24
            $retryIntervalSeconds = 5
            $webRequestStatusCode = 0

            for ($attempt = 1; $attempt -le $maxRetries; $attempt++)
            {
                try
                {
                    $webRequestReportServer = Invoke-WebRequest -Uri $reportServerUri -UseDefaultCredentials -UseBasicParsing -ErrorAction Stop
                    # if the request finishes successfully this should return status code 200.
                    $webRequestStatusCode = $webRequestReportServer.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 200)
                    {
                        Write-Verbose -Message "ReportServer is accessible (attempt $attempt)." -Verbose
                        break
                    }
                }
                catch
                {
                    <#
                        If the request generated an exception i.e. "HTTP Error 503. The service is unavailable."
                        we can pull the status code from the Exception.Response property.
                    #>
                    $webRequestResponse = $_.Exception.Response
                    $webRequestStatusCode = $webRequestResponse.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 0 -and $attempt -lt $maxRetries)
                    {
                        Write-Verbose -Message "ReportServer not yet accessible (attempt $attempt of $maxRetries). Waiting $retryIntervalSeconds seconds..." -Verbose
                        Start-Sleep -Seconds $retryIntervalSeconds
                    }
                    elseif ($webRequestStatusCode -eq 0 -and $attempt -eq $maxRetries)
                    {
                        # On the last attempt with status code 0, re-throw to get error details
                        Write-Verbose -Message "ReportServer still not accessible after $maxRetries attempts. Re-throwing exception for diagnostics." -Verbose
                        throw $_
                    }
                    elseif ($webRequestStatusCode -ne 0)
                    {
                        # If we got an actual HTTP error code, break and let the assertion handle it
                        Write-Verbose -Message "ReportServer returned HTTP status code $webRequestStatusCode (attempt $attempt)." -Verbose
                        break
                    }
                }
            }

            $webRequestStatusCode | Should-Be 200
        }

        It 'Should be able to access the Reports site without any error' {
            if ($script:sqlVersion -in @('140', '150', '160'))
            {
                # SSRS 2017 and 2019 do not support multiple instances
                $reportsUri = 'http://{0}/Reports' -f $env:COMPUTERNAME
            }
            else
            {
                $reportsUri = 'http://{0}/Reports_{1}' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes.InstanceName
            }

            # Retry logic to wait for Reports site to be ready (up to 2 minutes)
            $maxRetries = 24
            $retryIntervalSeconds = 5
            $webRequestStatusCode = 0

            for ($attempt = 1; $attempt -le $maxRetries; $attempt++)
            {
                try
                {
                    $webRequestReportServer = Invoke-WebRequest -Uri $reportsUri -UseDefaultCredentials -UseBasicParsing -ErrorAction Stop
                    # if the request finishes successfully this should return status code 200.
                    $webRequestStatusCode = $webRequestReportServer.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 200)
                    {
                        Write-Verbose -Message "Reports site is accessible (attempt $attempt)." -Verbose
                        break
                    }
                }
                catch
                {
                    <#
                        If the request generated an exception i.e. "HTTP Error 503. The service is unavailable."
                        we can pull the status code from the Exception.Response property.
                    #>
                    $webRequestResponse = $_.Exception.Response
                    $webRequestStatusCode = $webRequestResponse.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 0 -and $attempt -lt $maxRetries)
                    {
                        Write-Verbose -Message "Reports site not yet accessible (attempt $attempt of $maxRetries). Waiting $retryIntervalSeconds seconds..." -Verbose
                        Start-Sleep -Seconds $retryIntervalSeconds
                    }
                    elseif ($webRequestStatusCode -eq 0 -and $attempt -eq $maxRetries)
                    {
                        # On the last attempt with status code 0, re-throw to get error details
                        Write-Verbose -Message "Reports site still not accessible after $maxRetries attempts. Re-throwing exception for diagnostics." -Verbose
                        throw $_
                    }
                    elseif ($webRequestStatusCode -ne 0)
                    {
                        # If we got an actual HTTP error code, break and let the assertion handle it
                        Write-Verbose -Message "Reports site returned HTTP status code $webRequestStatusCode (attempt $attempt)." -Verbose
                        break
                    }
                }
            }

            $webRequestStatusCode | Should-Be 200
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_ConfigureSsl_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                    -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.UseSsl | Should-BeTrue
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }

        <#
            We expect this to throw any error. Usually 'Unable to connect to the remote server' but it
            can also throw and 'The underlying connection was closed: An unexpected error occurred on a send'.
            When we support SSL fully with this resource, this should not throw at all. So leaving this
            as this without testing for the correct error message on purpose.
        #>
        It 'Should not be able to access the ReportServer site and throw an error message' {
            if ($script:sqlVersion -in @('140', '150', '160'))
            {
                # SSRS 2017 and 2019 do not support multiple instances
                $reportServerUri = 'http://{0}/ReportServer' -f $env:COMPUTERNAME
            }
            else
            {
                $reportServerUri = 'http://{0}/ReportServer_{1}' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes.InstanceName
            }

            { Invoke-WebRequest -Uri $reportServerUri -UseDefaultCredentials -UseBasicParsing } | Should-Throw
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RestoreToNoSsl_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                    -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.UseSsl | Should-BeFalse
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Start-Sleep -Seconds $runAsProfileDelaySeconds

            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }

        It 'Should be able to access the ReportServer site without any error' {
            if ($script:sqlVersion -in @('140', '150', '160'))
            {
                # SSRS 2017 and 2019 do not support multiple instances
                $reportServerUri = 'http://{0}/ReportServer' -f $env:COMPUTERNAME
            }
            else
            {
                $reportServerUri = 'http://{0}/ReportServer_{1}' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes.InstanceName
            }

            # Retry logic to wait for ReportServer to be ready (up to 2 minutes)
            $maxRetries = 24
            $retryIntervalSeconds = 5
            $webRequestStatusCode = 0

            for ($attempt = 1; $attempt -le $maxRetries; $attempt++)
            {
                try
                {
                    $webRequestReportServer = Invoke-WebRequest -Uri $reportServerUri -UseDefaultCredentials -UseBasicParsing -ErrorAction Stop
                    # if the request finishes successfully this should return status code 200.
                    $webRequestStatusCode = $webRequestReportServer.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 200)
                    {
                        Write-Verbose -Message "ReportServer is accessible (attempt $attempt)." -Verbose
                        break
                    }
                }
                catch
                {
                    <#
                        If the request generated an exception i.e. "HTTP Error 503. The service is unavailable."
                        we can pull the status code from the Exception.Response property.
                    #>
                    $webRequestResponse = $_.Exception.Response
                    $webRequestStatusCode = $webRequestResponse.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 0 -and $attempt -lt $maxRetries)
                    {
                        Write-Verbose -Message "ReportServer not yet accessible (attempt $attempt of $maxRetries). Waiting $retryIntervalSeconds seconds..." -Verbose
                        Start-Sleep -Seconds $retryIntervalSeconds
                    }
                    elseif ($webRequestStatusCode -eq 0 -and $attempt -eq $maxRetries)
                    {
                        # On the last attempt with status code 0, re-throw to get error details
                        Write-Verbose -Message "ReportServer still not accessible after $maxRetries attempts. Re-throwing exception for diagnostics." -Verbose
                        throw $_
                    }
                    elseif ($webRequestStatusCode -ne 0)
                    {
                        # If we got an actual HTTP error code, break and let the assertion handle it
                        Write-Verbose -Message "ReportServer returned HTTP status code $webRequestStatusCode (attempt $attempt)." -Verbose
                        break
                    }
                }
            }

            $webRequestStatusCode | Should-Be 200
        }

        It 'Should be able to access the Reports site without any error' {
            if ($script:sqlVersion -in @('140', '150', '160'))
            {
                # SSRS 2017 and 2019 do not support multiple instances
                $reportsUri = 'http://{0}/Reports' -f $env:COMPUTERNAME
            }
            else
            {
                $reportsUri = 'http://{0}/Reports_{1}' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes.InstanceName
            }

            # Retry logic to wait for Reports site to be ready (up to 2 minutes)
            $maxRetries = 24
            $retryIntervalSeconds = 5
            $webRequestStatusCode = 0

            for ($attempt = 1; $attempt -le $maxRetries; $attempt++)
            {
                try
                {
                    $webRequestReportServer = Invoke-WebRequest -Uri $reportsUri -UseDefaultCredentials -UseBasicParsing -ErrorAction Stop
                    # if the request finishes successfully this should return status code 200.
                    $webRequestStatusCode = $webRequestReportServer.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 200)
                    {
                        Write-Verbose -Message "Reports site is accessible (attempt $attempt)." -Verbose
                        break
                    }
                }
                catch
                {
                    <#
                        If the request generated an exception i.e. "HTTP Error 503. The service is unavailable."
                        we can pull the status code from the Exception.Response property.
                    #>
                    $webRequestResponse = $_.Exception.Response
                    $webRequestStatusCode = $webRequestResponse.StatusCode -as [int]

                    if ($webRequestStatusCode -eq 0 -and $attempt -lt $maxRetries)
                    {
                        Write-Verbose -Message "Reports site not yet accessible (attempt $attempt of $maxRetries). Waiting $retryIntervalSeconds seconds..." -Verbose
                        Start-Sleep -Seconds $retryIntervalSeconds
                    }
                    elseif ($webRequestStatusCode -eq 0 -and $attempt -eq $maxRetries)
                    {
                        # On the last attempt with status code 0, re-throw to get error details
                        Write-Verbose -Message "Reports site still not accessible after $maxRetries attempts. Re-throwing exception for diagnostics." -Verbose
                        throw $_
                    }
                    elseif ($webRequestStatusCode -ne 0)
                    {
                        # If we got an actual HTTP error code, break and let the assertion handle it
                        Write-Verbose -Message "Reports site returned HTTP status code $webRequestStatusCode (attempt $attempt)." -Verbose
                        break
                    }
                }
            }

            $webRequestStatusCode | Should-Be 200
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_StopReportingServicesInstance_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }
    }
}
