<#
    .SYNOPSIS
        Provides discovery-time acquisition of integration test media.

    .DESCRIPTION
        Selects SQL Server and Reporting Services media, reuses completed files
        and caches terminal acquisition errors for each media dependency.

    .EXAMPLE
        Import-Module ./tests/TestHelpers/IntegrationMediaDownload.psm1

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
$script:mediaDiscoveryErrors = @{}
$localizedDataParameters = @{
    BindingVariable = 'localizedData'
    BaseDirectory = $PSScriptRoot
    FileName = 'IntegrationMediaDownload.strings.psd1'
    ErrorAction = 'Stop'
}
$previousErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = 'Stop'
Import-LocalizedData @localizedDataParameters
$ErrorActionPreference = $previousErrorActionPreference

<#
    .SYNOPSIS
        Opens a response for an integration media download.

    .DESCRIPTION
        Creates a streaming web response with bounded connection and read timeouts.
        The caller must dispose the returned response after reading its stream.

    .PARAMETER Uri
        The Microsoft ISO or installer download URI.

    .EXAMPLE
        $response = Open-SqlIntegrationMediaResponse -Uri $mediaUri

    .INPUTS
        None.

    .OUTPUTS
        System.Net.WebResponse
        The transport response that owns the download stream.
#>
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

<#
    .SYNOPSIS
        Acquires the media selected by an integration test configuration.

    .DESCRIPTION
        Runs during discovery before integration setup. Reuses completed files.
        Remembers terminal errors so later containers fail discovery without
        repeating the same exhausted download for every test file.

    .PARAMETER Configuration
        The pipeline TEST_CONFIGURATION category.

    .PARAMETER ReportingServices
        Acquires the Reporting Services installer instead of the SQL ISO.

    .EXAMPLE
        Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION

    .EXAMPLE
        Initialize-SqlIntegrationMedia -Configuration $env:TEST_CONFIGURATION -ReportingServices

    .INPUTS
        None.

    .OUTPUTS
        System.IO.FileInfo
        The completed ISO or installer.
#>
function Initialize-SqlIntegrationMedia
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019',
            'Integration_SQL2022', 'Integration_SQL2025', 'Integration_SQL2017_RS',
            'Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI')]
        [System.String]
        $Configuration,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ReportingServices
    )

    $mediaKind = if ($ReportingServices) { 'ReportingServices' } else { 'SqlIso' }
    $cacheKey = '{0}/{1}' -f $Configuration, $mediaKind
    if ($script:mediaDiscoveryErrors.ContainsKey($cacheKey))
    {
        throw $script:mediaDiscoveryErrors[$cacheKey]
    }

    $year = if ($Configuration -eq 'Integration_PowerBI') { '2022' } else { $Configuration -replace '^Integration_SQL|_RS$', '' }
    $sqlMediaUrls = @{
        '2016' = 'https://download.microsoft.com/download/9/0/7/907AD35F-9F9C-43A5-9789-52470555DB90/ENU/SQLServer2016SP1-FullSlipstream-x64-ENU.iso'
        '2017' = 'https://download.microsoft.com/download/E/F/2/EF23C21D-7860-4F05-88CE-39AA114B014B/SQLServer2017-x64-ENU.iso'
        '2019' = 'https://download.microsoft.com/download/7/c/1/7c14e92e-bdcb-4f89-b7cf-93543e7112d1/SQLServer2019-x64-ENU-Dev.iso'
        '2022' = 'https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso'
        '2025' = 'https://download.microsoft.com/download/dea8c210-c44a-4a9d-9d80-0c81578860c5/ENU/SQLServer2025-x64-ENU-EntDev.iso'
    }
    $reportingMediaUrls = @{
        '2017' = 'https://download.microsoft.com/download/e/6/4/e6477a2a-9b58-40f7-8ad6-62bb8491ea78/SQLServerReportingServices.exe'
        '2019' = 'https://download.microsoft.com/download/1/a/a/1aaa9177-3578-4931-b8f3-373b24f63342/SQLServerReportingServices.exe'
        '2022' = 'https://download.microsoft.com/download/8/3/2/832616ff-af64-42b5-a0b1-5eb07f71dec9/SQLServerReportingServices.exe'
        'PowerBI' = 'https://download.microsoft.com/download/2/7/3/2739a88a-4769-4700-8748-1a01ddf60974/PowerBIReportServer.exe'
    }

    try
    {
        if ($ReportingServices)
        {
            $key = if ($Configuration -eq 'Integration_PowerBI') { 'PowerBI' } else { $year }
            $uri = $reportingMediaUrls[$key]
            if (-not $uri)
            {
                throw ($script:localizedData.NoReportingInstaller -f $Configuration)
            }
            $fileName = if ($key -eq 'PowerBI') { 'PowerBIReportServer.exe' } else { 'SQLServerReportingServices.exe' }
        }
        else
        {
            $uri = $sqlMediaUrls[$year]
            $fileName = 'SQL{0}.iso' -f $year
        }

        $destination = Join-Path -Path $env:TEMP -ChildPath $fileName
        $resourceName = if ($ReportingServices) { 'SqlRSSetup' } else { 'SqlSetup' }
        $configurationPath = Join-Path -Path $PSScriptRoot -ChildPath "../Integration/Resources/DSC_$resourceName.config.json"
        if (Test-Path -LiteralPath $configurationPath -PathType Leaf)
        {
            $previousErrorActionPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Stop'
            $configurationJson = Get-Content -LiteralPath $configurationPath -Raw -ErrorAction 'Stop'
            $ErrorActionPreference = $previousErrorActionPreference
            $configurationData = $configurationJson | ConvertFrom-Json
            $pathProperty = if ($ReportingServices) { 'MediaPath' } else { 'ImagePath' }
            $configuredPaths = @($configurationData.AllNodes.$pathProperty | Select-Object -Unique)
            if ($configuredPaths.Count -ne 1 -or [System.String]::IsNullOrWhiteSpace($configuredPaths[0]))
            {
                throw ($script:localizedData.InvalidMediaConfiguration -f $pathProperty, $configurationPath)
            }
            $destination = $configuredPaths[0]
        }
        if (Test-Path -LiteralPath $destination -PathType Leaf)
        {
            $existing = Get-Item -LiteralPath $destination -ErrorAction 'Stop'
            if ($existing.Length -gt 0)
            {
                return $existing
            }
        }

        return Save-SqlIntegrationMediaFile -Uri $uri -DestinationPath $destination
    }
    catch
    {
        $script:mediaDiscoveryErrors[$cacheKey] = $_
        throw
    }
}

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
                            $script:localizedData.IncompleteDownload,
                            [System.Net.WebExceptionStatus]::ReceiveFailure)
                    }

                    if ($receivedLength -eq 0)
                    {
                        throw [System.IO.InvalidDataException]::new($script:localizedData.EmptyDownload)
                    }
                }
                finally
                {
                    $response.Dispose()
                }

                if ([System.IO.File]::Exists($DestinationPath))
                {
                    [System.IO.File]::Replace($partialPath, $DestinationPath,
                        [System.Management.Automation.Language.NullString]::Value)
                }
                else
                {
                    [System.IO.File]::Move($partialPath, $DestinationPath)
                }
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
                if ($retryAfter -match '^\s*[0-9]+\s*$')
                {
                    if (-not [int]::TryParse($retryAfter, [ref] $serverDelay) -or $serverDelay -gt 60)
                    {
                        throw
                    }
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

                Write-Warning -Message ($script:localizedData.RetryingDownload -f $attempt, $delaySeconds)
                Start-Sleep -Seconds $delaySeconds
            }
        }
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

Export-ModuleMember -Function Save-SqlIntegrationMediaFile, Initialize-SqlIntegrationMedia
