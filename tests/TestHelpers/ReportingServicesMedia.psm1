<#
    .SYNOPSIS
        Downloads Reporting Services test media with bounded retries.

    .DESCRIPTION
        Retries recognized transient HTTP and transport failures. Publishes the
        destination only after a download completes, and removes partial files.

    .PARAMETER Uri
        The Microsoft installer download URI.

    .PARAMETER DestinationPath
        The full path of the downloaded installer.

    .EXAMPLE
        Save-ReportingServicesMedia -Uri $mediaUri -DestinationPath $mediaPath

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Save-ReportingServicesMedia
{
    [CmdletBinding()]
    [OutputType()]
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

    try
    {
        $ProgressPreference = 'SilentlyContinue'

        for ($attempt = 1; $attempt -le 3; $attempt++)
        {
            try
            {
                $response = Invoke-WebRequest -Uri $Uri -OutFile $partialPath -PassThru -UseBasicParsing -TimeoutSec 300 -ErrorAction 'Stop'
                $contentLength = 0L
                if ($null -ne $response -and
                    -not $response.Headers['Content-Encoding'] -and
                    [long]::TryParse([string] $response.Headers['Content-Length'], [ref] $contentLength) -and
                    $contentLength -ge 0 -and
                    (Get-Item -LiteralPath $partialPath -ErrorAction 'Stop').Length -ne $contentLength)
                {
                    # Windows PowerShell can return success after a truncated response.
                    throw [System.Net.WebException]::new(
                        'Reporting Services media download did not receive the expected number of bytes.',
                        [System.Net.WebExceptionStatus]::ReceiveFailure)
                }

                Move-Item -LiteralPath $partialPath -Destination $DestinationPath -Force -ErrorAction 'Stop'
                return
            }
            catch
            {
                $exception = $_.Exception
                $retryable = $false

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
                    }

                    $exception = $exception.InnerException
                }

                if (-not $retryable -or $attempt -eq 3)
                {
                    throw
                }

                # Discard partial data before another full download.
                if (Test-Path -LiteralPath $partialPath)
                {
                    Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
                }

                Write-Warning -Message ('Reporting Services media download attempt {0}/3 failed transiently; retrying.' -f $attempt)
                Start-Sleep -Seconds (5 * $attempt)
            }
        }
    }
    finally
    {
        $ProgressPreference = $previousProgressPreference

        if (Test-Path -LiteralPath $partialPath)
        {
            Remove-Item -LiteralPath $partialPath -Force -ErrorAction 'Stop'
        }
    }
}

Export-ModuleMember -Function Save-ReportingServicesMedia
