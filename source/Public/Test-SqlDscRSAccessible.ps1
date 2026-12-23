<#
    .SYNOPSIS
        Tests if SQL Server Reporting Services sites are accessible.

    .DESCRIPTION
        Tests if SQL Server Reporting Services or Power BI Report Server
        web sites are accessible by making HTTP requests to the configured
        URLs.

        This command can be used to verify that a Reporting Services instance
        is fully configured and responding to web requests after initialization.

        The command supports two modes:
        - Configuration mode: Uses a CIM configuration instance to automatically
          detect the configured URLs from URL reservations.
        - URI mode: Uses explicitly specified URIs for the ReportServer and/or
          Reports sites.

        When using the Configuration parameter set, a dynamic `-Site` parameter
        becomes available that allows selecting which sites to test. The available
        sites are determined from the URL reservations configured for the instance.

    .PARAMETER Configuration
        Specifies the `MSReportServer_ConfigurationSetting` CIM instance for
        the Reporting Services instance. This can be obtained using the
        `Get-SqlDscRSConfiguration` command. This parameter accepts pipeline
        input.

    .PARAMETER ServerName
        Specifies the server name to use when constructing URLs from the
        configuration. Defaults to the local computer name.

    .PARAMETER ReportServerUri
        Specifies the explicit URI for the ReportServer web service to test.
        This parameter is used in the Uri parameter set.

    .PARAMETER ReportsUri
        Specifies the explicit URI for the Reports web portal to test.
        This parameter is used in the Uri parameter set.

    .PARAMETER TimeoutSeconds
        Specifies the maximum time in seconds to wait for the sites to become
        accessible. Defaults to 120 seconds.

    .PARAMETER RetryIntervalSeconds
        Specifies the interval in seconds between retry attempts. Defaults to
        5 seconds.

    .PARAMETER Detailed
        When specified, returns a detailed object containing accessibility
        status, HTTP status codes, and URIs for each site instead of a
        simple boolean.

    .EXAMPLE
        Get-SqlDscRSConfiguration -InstanceName 'SSRS' | Test-SqlDscRSAccessible

        Tests if all configured sites for the SSRS instance are accessible.
        Returns `$true` if all sites return HTTP 200, `$false` otherwise.

    .EXAMPLE
        $config = Get-SqlDscRSConfiguration -InstanceName 'SSRS'
        Test-SqlDscRSAccessible -Configuration $config -Site 'ReportServerWebService'

        Tests if only the ReportServerWebService site is accessible for the
        SSRS instance.

    .EXAMPLE
        Test-SqlDscRSAccessible -ReportServerUri 'http://localhost/ReportServer' -ReportsUri 'http://localhost/Reports'

        Tests if the specified ReportServer and Reports URIs are accessible
        using explicit URIs.

    .EXAMPLE
        Get-SqlDscRSConfiguration -InstanceName 'SSRS' | Test-SqlDscRSAccessible -Detailed

        Tests if all configured sites are accessible and returns a detailed
        object with status information for each site.

    .INPUTS
        `Microsoft.Management.Infrastructure.CimInstance`

        Accepts MSReportServer_ConfigurationSetting CIM instance via pipeline.

    .OUTPUTS
        `System.Boolean`

        Returns `$true` if all specified sites return HTTP 200, `$false` otherwise.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject[]`

        When `-Detailed` is specified, returns an array of objects, one for
        each site tested, containing:
        - `Site`: The site name (e.g., 'ReportServerWebService', 'ReportServerWebApp').
        - `Accessible`: Boolean indicating if the site is accessible.
        - `StatusCode`: HTTP status code returned from the site.
        - `Uri`: The URI that was tested.

    .NOTES
        This command uses `Invoke-WebRequest` with `-UseDefaultCredentials`
        to authenticate to the Reporting Services sites.
#>
function Test-SqlDscRSAccessible
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input the rule cannot validate.')]
    [CmdletBinding(DefaultParameterSetName = 'Configuration')]
    [OutputType([System.Boolean])]
    [OutputType([System.Management.Automation.PSCustomObject[]])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'Configuration')]
        [System.Object]
        $Configuration,

        [Parameter(ParameterSetName = 'Configuration')]
        [System.String]
        $ServerName,

        [Parameter(ParameterSetName = 'Uri')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ReportServerUri,

        [Parameter(ParameterSetName = 'Uri')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ReportsUri,

        [Parameter()]
        [System.Int32]
        $TimeoutSeconds = 120,

        [Parameter()]
        [ValidateRange(1, 2147483647)]
        [System.Int32]
        $RetryIntervalSeconds = 5,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Detailed
    )

    dynamicparam
    {
        $hasConfiguration = $PSBoundParameters.ContainsKey('Configuration')
        $reservationError = $null

        if ($hasConfiguration)
        {
            $paramDictionary = [System.Management.Automation.RuntimeDefinedParameterDictionary]::new()
            $attributeCollection = [System.Collections.ObjectModel.Collection[System.Attribute]]::new()
            $siteAttribute = [System.Management.Automation.ParameterAttribute]::new()
            $siteAttribute.ParameterSetName = 'Configuration'
            $attributeCollection.Add($siteAttribute)

            try
            {
                $urlReservations = Get-SqlDscRSUrlReservation -Configuration $PSBoundParameters['Configuration'] -ErrorAction 'Stop'

                if ($urlReservations -and $urlReservations.Application)
                {
                    $availableSites = $urlReservations.Application | Select-Object -Unique -ErrorAction 'Stop'
                    $attributeCollection.Add([System.Management.Automation.ValidateSetAttribute]::new($availableSites))
                }
            }
            catch
            {
                # Report the lookup failure in process where the command can return a Boolean.
                $reservationError = $_
            }

            $siteParameter = [System.Management.Automation.RuntimeDefinedParameter]::new(
                'Site',
                [System.String[]],
                $attributeCollection
            )

            $paramDictionary.Add('Site', $siteParameter)
            return $paramDictionary
        }
    }

    process
    {
        $urisToTest = @{}

        if ($PSCmdlet.ParameterSetName -eq 'Configuration')
        {
            $instanceName = $Configuration.InstanceName

            Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_Testing -f $instanceName)

            try
            {
                # Pipeline input is unavailable during dynamic parameter binding.
                if (-not $hasConfiguration)
                {
                    $reservationError = $null
                    $urlReservations = Get-SqlDscRSUrlReservation -Configuration $Configuration -ErrorAction 'Stop'

                    if ($urlReservations -and $urlReservations.Application)
                    {
                        $availableSites = $urlReservations.Application | Select-Object -Unique -ErrorAction 'Stop'
                    }
                }

                if (-not $reservationError -and $urlReservations -and $urlReservations.Application -and -not $PSBoundParameters.ContainsKey('ServerName'))
                {
                    $ServerName = Get-ComputerName -ErrorAction 'Stop'
                }
            }
            catch
            {
                $reservationError = $_
            }

            if ($reservationError)
            {
                $PSCmdlet.WriteError($reservationError)

                if ($Detailed.IsPresent)
                {
                    return
                }

                return $false
            }

            if (-not $urlReservations -or -not $urlReservations.Application)
            {
                $errorMessage = $script:localizedData.Test_SqlDscRSAccessible_NoUrlReservations -f $instanceName

                $exception = New-Exception -Message $errorMessage

                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'TSRSA0001' -ErrorCategory 'InvalidOperation' -TargetObject $Configuration

                $PSCmdlet.WriteError($errorRecord)

                if ($Detailed.IsPresent)
                {
                    return
                }

                return $false
            }

            # Determine which sites to test
            $sitesToTest = if ($PSBoundParameters.ContainsKey('Site'))
            {
                $PSBoundParameters['Site']
            }
            else
            {
                $availableSites
            }

            # Build URIs for each site
            foreach ($site in $sitesToTest)
            {
                $siteIndex = [System.Array]::IndexOf($urlReservations.Application, $site)

                if ($siteIndex -lt 0 -or $siteIndex -ge $urlReservations.UrlString.Count -or
                    $urlReservations.UrlString[$siteIndex] -notmatch '^(https?)://[^:]+:(\d+)')
                {
                    $errorMessage = $script:localizedData.Test_SqlDscRSAccessible_SiteNotConfigured -f $site, $instanceName

                    $exception = New-Exception -Message $errorMessage

                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'TSRSA0002' -ErrorCategory 'InvalidArgument' -TargetObject $site

                    $PSCmdlet.WriteError($errorRecord)

                    if ($Detailed.IsPresent)
                    {
                        return
                    }

                    return $false
                }

                $protocol = $Matches[1]
                $port = $Matches[2]

                # Determine virtual directory based on site type
                $virtualDirectory = switch -Regex ($site)
                {
                    'ReportServerWebService'
                    {
                        $Configuration.VirtualDirectoryReportServer
                    }

                    'ReportServerWebApp|ReportManager'
                    {
                        $Configuration.VirtualDirectoryReportManager
                    }

                    default
                    {
                        $site
                    }
                }

                if (($port -eq '80' -and $protocol -eq 'http') -or ($port -eq '443' -and $protocol -eq 'https'))
                {
                    $urisToTest[$site] = '{0}://{1}/{2}' -f $protocol, $ServerName, $virtualDirectory
                }
                else
                {
                    $urisToTest[$site] = '{0}://{1}:{2}/{3}' -f $protocol, $ServerName, $port, $virtualDirectory
                }
            }
        }
        else
        {
            # Uri parameter set
            Write-Verbose -Message $script:localizedData.Test_SqlDscRSAccessible_TestingExplicitUris

            if ($PSBoundParameters.ContainsKey('ReportServerUri'))
            {
                $urisToTest['ReportServerWebService'] = $ReportServerUri
            }

            if ($PSBoundParameters.ContainsKey('ReportsUri'))
            {
                $urisToTest['ReportServerWebApp'] = $ReportsUri
            }

            if ($urisToTest.Count -eq 0)
            {
                $errorMessage = $script:localizedData.Test_SqlDscRSAccessible_NoUrisSpecified

                $exception = New-Exception -Message $errorMessage

                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'TSRSA0003' -ErrorCategory 'InvalidArgument' -TargetObject $urisToTest

                $PSCmdlet.WriteError($errorRecord)

                if ($Detailed.IsPresent)
                {
                    return
                }

                return $false
            }
        }

        # Test each URI with retry logic
        $maxRetries = [System.Math]::Ceiling($TimeoutSeconds / $RetryIntervalSeconds)
        $results = @{}
        $allAccessible = $true

        foreach ($siteEntry in $urisToTest.GetEnumerator())
        {
            $siteName = $siteEntry.Key
            $siteUri = $siteEntry.Value
            $statusCode = 0
            $accessible = $false

            Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_TestingSite -f $siteName, $siteUri)

            for ($attempt = 1; $attempt -le $maxRetries; $attempt++)
            {
                try
                {
                    $webRequest = Invoke-WebRequest -Uri $siteUri -UseDefaultCredentials -UseBasicParsing -ErrorAction 'Stop'
                    $statusCode = $webRequest.StatusCode -as [System.Int32]

                    if ($statusCode -eq 200)
                    {
                        Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_SiteAccessible -f $siteName, $attempt)
                        $accessible = $true

                        break
                    }
                }
                catch
                {
                    # Only network failures and HTTP responses describe site availability.
                    if ($_.Exception -isnot [System.Net.WebException] -and
                        $_.Exception -isnot [System.Net.Http.HttpRequestException] -and
                        $_.Exception -isnot [System.Threading.Tasks.TaskCanceledException])
                    {
                        $PSCmdlet.WriteError($_)

                        if ($Detailed.IsPresent)
                        {
                            return
                        }

                        return $false
                    }

                    $statusCode = 0
                    if ($_.Exception.PSObject.Properties['Response'] -and $_.Exception.Response)
                    {
                        $statusCode = [System.Int32] $_.Exception.Response.StatusCode
                    }

                    # Retry on connection errors (status code 0) or server errors (5xx)
                    # Server errors like 503 (Service Unavailable) are transient and
                    # can occur when the service is starting up after a restart.
                    $shouldRetry = ($statusCode -eq 0 -or ($statusCode -ge 500 -and $statusCode -lt 600)) -and $attempt -lt $maxRetries

                    if ($shouldRetry)
                    {
                        Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_RetryingAccess -f $siteName, $attempt, $maxRetries, $RetryIntervalSeconds)

                        try
                        {
                            Start-Sleep -Seconds $RetryIntervalSeconds -ErrorAction 'Stop'
                        }
                        catch
                        {
                            $PSCmdlet.WriteError($_)

                            if ($Detailed.IsPresent)
                            {
                                return
                            }

                            return $false
                        }
                    }
                    elseif ($statusCode -ne 0)
                    {
                        Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_SiteReturnedError -f $siteName, $statusCode)

                        break
                    }
                }
            }

            if (-not $accessible)
            {
                Write-Verbose -Message ($script:localizedData.Test_SqlDscRSAccessible_SiteNotAccessible -f $siteName, $maxRetries)
                $allAccessible = $false
            }

            $results[$siteName] = @{
                Accessible = $accessible
                StatusCode = $statusCode
                Uri        = $siteUri
            }
        }

        if ($Detailed.IsPresent)
        {
            # Return an array of detailed results for each site tested
            $detailedResults = foreach ($siteEntry in $results.GetEnumerator())
            {
                [PSCustomObject] @{
                    Site       = $siteEntry.Key
                    Accessible = $siteEntry.Value.Accessible
                    StatusCode = $siteEntry.Value.StatusCode
                    Uri        = $siteEntry.Value.Uri
                }
            }

            return $detailedResults
        }

        return $allAccessible
    }
}
