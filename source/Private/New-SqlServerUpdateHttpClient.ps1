<#
    .SYNOPSIS
        Creates an HTTP client for SQL Server servicing.

    .DESCRIPTION
        Returns a client that decompresses responses and leaves redirect
        checks to the caller. The caller must dispose the client.

    .EXAMPLE
        New-SqlServerUpdateHttpClient

        Creates a client for a servicing request.

    .INPUTS
        None.

    .OUTPUTS
        `System.Net.Http.HttpClient`

        Returns an HTTP client with automatic redirection disabled.
#>
function New-SqlServerUpdateHttpClient
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This function only configures an in-memory HTTP client. The caller sends requests and controls file writes.')]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseOutputTypeCorrectly', '', Justification = 'The type name is declared as a string because Windows PowerShell may need to load System.Net.Http before it can resolve the type.')]
    [CmdletBinding()]
    [OutputType('System.Net.Http.HttpClient')]
    param ()

    try
    {
        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            Add-Type -AssemblyName 'System.Net.Http' -ErrorAction 'Stop'
        }

        $handler = [System.Net.Http.HttpClientHandler]::new()
        $handler.AllowAutoRedirect = $false
        $handler.AutomaticDecompression = [System.Net.DecompressionMethods]::GZip -bor [System.Net.DecompressionMethods]::Deflate
        $client = [System.Net.Http.HttpClient]::new($handler)
        $client.Timeout = [System.TimeSpan]::FromMinutes(10)
        $client.DefaultRequestHeaders.UserAgent.ParseAdd('SqlServerDsc')

        return $client
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
