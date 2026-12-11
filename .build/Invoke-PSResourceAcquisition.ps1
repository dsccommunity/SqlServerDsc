<#
    .SYNOPSIS
        Acquires a PowerShell resource with bounded transient HTTP retries.

    .DESCRIPTION
        Retries Save-PSResource or Install-PSResource only for identified HTTP
        408, 429, 500, 502, 503, and 504 failures. Uses three attempts with
        five- and ten-second delays, preserving successful output and the final
        error. Does not require any modules to load the helper.

    .PARAMETER Operation
        Save or Install, selecting the corresponding PSResourceGet command.

    .PARAMETER Parameters
        Parameters for that command. ErrorAction is set to Stop in a copy so
        acquisition errors can be classified without changing the caller's splat.

    .INPUTS
        None.

    .OUTPUTS
        `System.Object`. The successful acquisition command's output, if any.

    .EXAMPLE
        Invoke-PSResourceAcquisition -Operation Save -Parameters @{
            Name = 'Pester'; Version = '6.0.0'; Path = './output/RequiredModules'
            Repository = 'PSGallery'; TrustRepository = $true
        }

        Saves the specified version, retrying only eligible HTTP failures.

    .EXAMPLE
        Invoke-PSResourceAcquisition -Operation Install -Parameters @{
            Name = 'SqlServer'; Version = '22.2.0'; Scope = 'CurrentUser'
            Repository = 'PSGallery'; TrustRepository = $true; PassThru = $true
        }

        Installs the specified version and returns its resource information.

    .NOTES
        Retry-After on HTTP 429 can extend a delay up to 60 seconds; longer server
        delays fail without another attempt. Attempts do not bound an in-flight call.
#>
function Invoke-PSResourceAcquisition
{
    [CmdletBinding()]
    [OutputType([System.Object])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Save', 'Install')]
        [System.String] $Operation,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable] $Parameters
    )

    $commandParameters = $Parameters.Clone()
    $commandParameters.ErrorAction = 'Stop'
    $ErrorActionPreference = 'Stop'
    $commandName = '{0}-PSResource' -f $Operation
    $callerErrors = $null
    $originalErrorCount = 0
    if ($PSBoundParameters.ContainsKey('ErrorVariable'))
    {
        $errorVariableName = $PSBoundParameters.ErrorVariable.TrimStart('+')
        $callerErrors = $PSCmdlet.GetVariableValue($errorVariableName)
        if ($callerErrors -is [System.Collections.IList])
        {
            $originalErrorCount = $callerErrors.Count
        }
    }

    for ($attempt = 1; $attempt -le 3; $attempt++)
    {
        try
        {
            # Buffer output so a failed attempt cannot emit a partial result.
            $acquiredResource = & $commandName @commandParameters
            # PowerShell also captures handled errors in an outer ErrorVariable.
            if ($callerErrors -is [System.Collections.IList] -and -not $callerErrors.IsReadOnly)
            {
                while ($callerErrors.Count -gt $originalErrorCount)
                {
                    $callerErrors.RemoveAt($callerErrors.Count - 1)
                }
            }

            if ($null -ne $acquiredResource)
            {
                return $acquiredResource
            }

            return
        }
        catch
        {
            $statusCode = $null
            $retryHeaders = $null
            $exception = $_.Exception
            while ($null -ne $exception)
            {
                $statusValue = $null
                if ($exception.PSObject.Properties['StatusCode'])
                {
                    $statusValue = $exception.StatusCode
                }

                if ($exception.PSObject.Properties['Response'] -and $null -ne $exception.Response)
                {
                    if ($null -eq $statusValue -and $exception.Response.PSObject.Properties['StatusCode'])
                    {
                        $statusValue = $exception.Response.StatusCode
                    }

                    if ($exception.Response.PSObject.Properties['Headers'])
                    {
                        $retryHeaders = $exception.Response.Headers
                    }
                }

                $parsedStatus = 0
                if ($statusValue -is [System.Enum])
                {
                    $parsedStatus = [System.Int32] $statusValue
                }
                elseif ($null -ne $statusValue)
                {
                    $null = [System.Int32]::TryParse([System.String] $statusValue, [ref] $parsedStatus)
                }

                if ($parsedStatus -ge 100 -and $parsedStatus -le 599)
                {
                    $statusCode = $parsedStatus
                    break
                }

                $exception = $exception.InnerException
            }

            # Prefer typed statuses anywhere in the chain over outer message text.
            if ($null -eq $statusCode)
            {
                $exception = $_.Exception
                while ($null -ne $exception)
                {
                    if ($exception.Message -match 'Response status code does not indicate success:\s*(\d{3})\b')
                    {
                        $statusCode = [System.Int32] $Matches[1]
                        break
                    }

                    $exception = $exception.InnerException
                }
            }

            if ($attempt -eq 3 -or $statusCode -notin @(408, 429, 500, 502, 503, 504))
            {
                throw
            }

            $delaySeconds = 5 * $attempt
            if ($statusCode -eq 429 -and $null -ne $retryHeaders)
            {
                $retryAfter = $null
                if ($retryHeaders -is [System.Collections.IDictionary] -or
                    $retryHeaders -is [System.Collections.Specialized.NameValueCollection])
                {
                    $retryAfter = $retryHeaders['Retry-After']
                }
                elseif ($retryHeaders.PSObject.Properties['RetryAfter'])
                {
                    $retryAfter = [System.String] $retryHeaders.RetryAfter
                }
                elseif ($retryHeaders.PSObject.Properties['Retry-After'])
                {
                    $retryAfter = $retryHeaders.'Retry-After'
                }

                $retryAfterSeconds = [System.Int64] 0
                $retryAt = [System.DateTimeOffset]::MinValue
                if ([System.Int64]::TryParse([System.String] $retryAfter, [ref] $retryAfterSeconds))
                {
                    $delaySeconds = [System.Math]::Max($delaySeconds, $retryAfterSeconds)
                }
                elseif ([System.DateTimeOffset]::TryParse([System.String] $retryAfter,
                    [System.Globalization.CultureInfo]::InvariantCulture,
                    [System.Globalization.DateTimeStyles]::AssumeUniversal, [ref] $retryAt))
                {
                    $now = [System.DateTimeOffset] (Get-Date).ToUniversalTime()
                    $delaySeconds = [System.Math]::Max($delaySeconds, [System.Math]::Ceiling(($retryAt - $now).TotalSeconds))
                }

                if ($delaySeconds -gt 60)
                {
                    throw
                }
            }

            $resourceName = (@($Parameters.Name) | ForEach-Object {
                if ($_ -match '^[A-Za-z0-9_.-]+$') { $_ } else { '<resource>' }
            }) -join ', '
            $version = 'unspecified'
            if ($Parameters['Version'] -and $Parameters['Version'] -match '^[A-Za-z0-9.*+,\[\]() -]+$')
            {
                $version = $Parameters.Version
            }

            Write-Warning -Message ('Resource {0} ({1}): HTTP {2} on attempt {3}/3; retrying in {4} seconds.' -f
                $resourceName, $version, $statusCode, $attempt, $delaySeconds)
            Start-Sleep -Seconds $delaySeconds
        }
    }
}
