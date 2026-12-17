<#
    .SYNOPSIS
        Downloads SQL Server and Reporting Services test media with bounded retries.

    .DESCRIPTION
        Retries recognized transient HTTP and transport failures. Publishes the
        destination only after a download completes, and removes partial files.

    .PARAMETER Uri
        The Microsoft ISO or installer download URI.

    .PARAMETER DestinationPath
        The full path of the downloaded media file.

    .EXAMPLE
        Save-SqlIntegrationMediaFile -Uri $mediaUri -DestinationPath $mediaPath

    .INPUTS
        None.

    .OUTPUTS
        System.IO.FileInfo
        The completed media file.
#>
$script:failedMedia = @{}

function Open-SqlIntegrationMediaResponse
{
    [CmdletBinding()]
    [OutputType([System.Net.WebResponse])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri
    )

    $request = [System.Net.WebRequest]::Create($Uri)
    $request.Timeout = 300000
    $request.ReadWriteTimeout = 300000
    return $request.GetResponse()
}

function Save-SqlIntegrationMediaFile
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DestinationPath
    )

    $partialPath = '{0}.{1}.partial' -f $DestinationPath, [System.IO.Path]::GetRandomFileName()
    $previousProgressPreference = $ProgressPreference
    $previousSecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol

    try
    {
        $ProgressPreference = 'SilentlyContinue'
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

        for ($attempt = 1; $attempt -le 3; $attempt++)
        {
            try
            {
                $response = Open-SqlIntegrationMediaResponse -Uri $Uri
                try
                {
                    $sourceStream = $response.GetResponseStream()
                    $targetStream = $null
                    try
                    {
                        $targetStream = [System.IO.File]::Open($partialPath, [System.IO.FileMode]::CreateNew)
                        $sourceStream.CopyTo($targetStream, 81920)
                        $receivedLength = $targetStream.Length
                    }
                    finally
                    {
                        if ($null -ne $targetStream) { $targetStream.Dispose() }
                        $sourceStream.Dispose()
                    }

                    if ($response.ContentLength -ge 0 -and $receivedLength -ne $response.ContentLength)
                    {
                        throw [System.Net.WebException]::new(
                            'Integration media download did not receive the expected number of bytes.',
                            [System.Net.WebExceptionStatus]::ReceiveFailure)
                    }

                    if ($receivedLength -eq 0)
                    {
                        throw [System.IO.InvalidDataException]::new('Integration media download was empty.')
                    }
                }
                finally
                {
                    $response.Dispose()
                }

                Move-Item -LiteralPath $partialPath -Destination $DestinationPath -Force -ErrorAction 'Stop'
                $script:failedMedia.Remove([System.IO.Path]::GetExtension($DestinationPath).ToLowerInvariant())
                return Get-Item -LiteralPath $DestinationPath -ErrorAction 'Stop'
            }
            catch
            {
                $exception = $_.Exception
                $retryable = $false
                $retryAfter = $null

                while ($null -ne $exception)
                {
                    if ($exception.GetType().FullName -eq 'System.Net.Http.HttpIOException' -and
                        [string] $exception.HttpRequestError -eq 'ResponseEnded')
                    {
                        $retryable = $true
                    }

                    if ($exception -is [System.Net.WebException])
                    {
                        $retryable = $retryable -or $exception.Status -in @(
                            [System.Net.WebExceptionStatus]::ConnectionClosed
                            [System.Net.WebExceptionStatus]::ConnectFailure
                            [System.Net.WebExceptionStatus]::ReceiveFailure
                            [System.Net.WebExceptionStatus]::Timeout
                        )
                    }

                    if ($exception -is [System.Net.Sockets.SocketException])
                    {
                        $retryable = $retryable -or $exception.SocketErrorCode -in @(
                            [System.Net.Sockets.SocketError]::ConnectionReset
                            [System.Net.Sockets.SocketError]::ConnectionAborted
                            [System.Net.Sockets.SocketError]::NetworkReset
                            [System.Net.Sockets.SocketError]::TimedOut
                        )
                    }

                    if ($null -ne $exception.PSObject.Properties['Response'] -and $null -ne $exception.Response)
                    {
                        $retryable = $retryable -or [int] $exception.Response.StatusCode -in @(408, 429, 500, 502, 503, 504)
                        if ($null -ne $exception.Response.Headers)
                        {
                            $retryAfter = [string] $exception.Response.Headers['Retry-After']
                        }
                        if ($exception.Response -is [System.IDisposable])
                        {
                            $exception.Response.Dispose()
                        }
                    }

                    $exception = $exception.InnerException
                }

                if (-not $retryable -or $attempt -eq 3)
                {
                    throw
                }

                $delaySeconds = 5 * $attempt
                $serverDelay = 0
                $retryDate = [System.DateTimeOffset]::MinValue
                if ([int]::TryParse($retryAfter, [ref] $serverDelay))
                {
                    $delaySeconds = [System.Math]::Max($delaySeconds, $serverDelay)
                }
                elseif ([System.DateTimeOffset]::TryParse($retryAfter, [ref] $retryDate))
                {
                    $delaySeconds = [System.Math]::Max($delaySeconds,
                        [System.Math]::Ceiling(($retryDate - [System.DateTimeOffset]::UtcNow).TotalSeconds))
                }

                if ($delaySeconds -gt 60)
                {
                    throw
                }

                # Discard partial data before another full download.
                if (Test-Path -LiteralPath $partialPath)
                {
                    Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
                }

                Write-Warning -Message ('Integration media download attempt {0}/3 failed transiently; retrying in {1} seconds.' -f $attempt, $delaySeconds)
                Start-Sleep -Seconds $delaySeconds
            }
        }
    }
    catch
    {
        $script:failedMedia[[System.IO.Path]::GetExtension($DestinationPath).ToLowerInvariant()] = $true
        throw
    }
    finally
    {
        $ProgressPreference = $previousProgressPreference
        [System.Net.ServicePointManager]::SecurityProtocol = $previousSecurityProtocol

        if (Test-Path -LiteralPath $partialPath)
        {
            Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
        }
    }
}

<#
    .SYNOPSIS
        Checks whether an integration media prerequisite failed to download.

    .DESCRIPTION
        Allows later ordered integration suites to skip their setup and tests
        only if the SQL ISO or Reporting Services installer they need failed.

    .PARAMETER MediaType
        The prerequisite media required by the suite.

    .EXAMPLE
        Test-SqlIntegrationMediaFailure -MediaType 'SqlServer'

    .INPUTS
        None.

    .OUTPUTS
        System.Boolean
        Whether a required media download failed.
#>
function Test-SqlIntegrationMediaFailure
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('SqlServer', 'ReportingServices')]
        [System.String[]]
        $MediaType
    )

    foreach ($type in $MediaType)
    {
        $extension = if ($type -eq 'SqlServer') { '.iso' } else { '.exe' }
        if ($script:failedMedia.ContainsKey($extension))
        {
            return $true
        }
    }

    return $false
}

Export-ModuleMember -Function Save-SqlIntegrationMediaFile, Test-SqlIntegrationMediaFailure
