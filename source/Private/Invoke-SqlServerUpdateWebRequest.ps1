<#
    .SYNOPSIS
        Makes an explicit request for SQL Server servicing data.

    .DESCRIPTION
        Makes HTTPS requests and verifies the protocol at each redirect.
        Enables TLS 1.2 in Windows PowerShell for the request.

    .PARAMETER Uri
        Specifies the HTTPS endpoint.

    .PARAMETER Body
        Specifies the form data for an optional POST request.

    .PARAMETER OutFile
        Specifies a file path for the response body.

    .PARAMETER Force
        Suppresses confirmation before writing the response to a file.

    .EXAMPLE
        Invoke-SqlServerUpdateWebRequest -Uri 'https://aka.ms/sqlserverbuilds'

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns Content and RawContentStream unless the caller specifies an
        output file.
#>
function Invoke-SqlServerUpdateWebRequest
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri,

        [Parameter()]
        [System.Collections.IDictionary]
        $Body,

        [Parameter()]
        [System.String]
        $OutFile,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    $hostname = $null
    if ($Uri.IsAbsoluteUri)
    {
        $hostname = $Uri.Host
    }

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    if ($OutFile)
    {
        $description = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadDescription -f $hostname, $OutFile
        $confirmation = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadConfirmation -f $OutFile
        $caption = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadCaption

        if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
        {
            return
        }
    }

    $currentUri = $Uri
    $form = $null
    $client = $null
    $previousProtocol = [System.Net.ServicePointManager]::SecurityProtocol

    try
    {
        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            # PowerShell resolves the client's OutputType before the function body runs.
            Add-Type -AssemblyName 'System.Net.Http' -ErrorAction 'Stop'
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
        }

        $client = New-SqlServerUpdateHttpClient -ErrorAction 'Stop'

        if ($null -ne $Body)
        {
            $form = [System.Collections.Generic.Dictionary[System.String, System.String]]::new()
            foreach ($key in $Body.Keys)
            {
                $form.Add($key, [System.String] $Body[$key])
            }
        }

        $maximumRedirects = 5
        for ($hop = 0; $hop -le $maximumRedirects; $hop++)
        {
            if (-not $currentUri.IsAbsoluteUri -or $currentUri.Scheme -ne 'https')
            {
                break
            }

            $method = [System.Net.Http.HttpMethod]::Get
            if ($null -ne $form)
            {
                $method = [System.Net.Http.HttpMethod]::Post
            }

            $request = [System.Net.Http.HttpRequestMessage]::new($method, $currentUri)
            $response = $null
            $timeout = $null
            $destination = $null

            try
            {
                if ($null -ne $form)
                {
                    $request.Content = [System.Net.Http.FormUrlEncodedContent]::new($form)
                }

                $timeout = [System.Threading.CancellationTokenSource]::new([System.TimeSpan]::FromMinutes(10))
                $response = $client.SendAsync($request, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead, $timeout.Token).GetAwaiter().GetResult()
                $statusCode = [System.Int32] $response.StatusCode

                if ($statusCode -in @(300, 301, 302, 303, 307, 308) -and $response.Headers.Location)
                {
                    $currentUri = [System.Uri]::new($currentUri, $response.Headers.Location)
                    if ($statusCode -in @(301, 302, 303))
                    {
                        $form = $null
                    }

                    continue
                }

                $null = $response.EnsureSuccessStatusCode()
                $contentStream = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
                if ($OutFile)
                {
                    $destination = [System.IO.File]::Create($OutFile)
                    $null = $contentStream.CopyToAsync($destination, 81920, $timeout.Token).GetAwaiter().GetResult()
                    return
                }

                $destination = [System.IO.MemoryStream]::new()
                $null = $contentStream.CopyToAsync($destination, 81920, $timeout.Token).GetAwaiter().GetResult()
                $destination.Position = 0
                $content = $null
                $contentType = $response.Content.Headers.ContentType
                if ($null -eq $contentType -or $contentType.MediaType -like 'text/*')
                {
                    $encoding = [System.Text.Encoding]::UTF8
                    if ($contentType -and $contentType.CharSet)
                    {
                        $encoding = [System.Text.Encoding]::GetEncoding($contentType.CharSet.Trim('"'))
                    }

                    $reader = [System.IO.StreamReader]::new($destination, $encoding, $true, 1024, $true)
                    try
                    {
                        $content = $reader.ReadToEnd()
                    }
                    finally
                    {
                        $reader.Dispose()
                    }

                    $destination.Position = 0
                }

                $result = [PSCustomObject] @{
                    Content          = $content
                    RawContentStream = $destination
                }

                $destination = $null
                return $result
            }
            finally
            {
                if ($destination)
                {
                    $destination.Dispose()
                }

                if ($response)
                {
                    $response.Dispose()
                }

                if ($timeout)
                {
                    $timeout.Dispose()
                }

                $request.Dispose()
            }
        }
    }
    catch
    {
        # Report the same redacted error for transport and redirect failures below.
        $null = $_
    }
    finally
    {
        if ($client)
        {
            $client.Dispose()
        }

        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            [System.Net.ServicePointManager]::SecurityProtocol = $previousProtocol
        }
    }

    # Web errors can include a signed URL or response content.
    $message = $script:localizedData.Invoke_SqlServerUpdateWebRequest_Failed -f $hostname
    $exception = New-Exception -Message $message
    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'ISSUWR0001' -ErrorCategory 'ConnectionError' -TargetObject $hostname
    $PSCmdlet.ThrowTerminatingError($errorRecord)
}
