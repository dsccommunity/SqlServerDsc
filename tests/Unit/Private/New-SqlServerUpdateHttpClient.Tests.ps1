[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'New-SqlServerUpdateHttpClient' {
    BeforeAll {
        if ($PSEdition -eq 'Desktop')
        {
            Add-Type -AssemblyName 'System.Net.Http' -ErrorAction 'Stop'
        }
    }

    Context 'When creating a client for SQL Server servicing' {
        It 'Should return an HTTP client with a ten-minute timeout and the SqlServerDsc user agent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockClient = New-SqlServerUpdateHttpClient

                try
                {
                    Should-HaveType -Actual $mockClient -Expected ([System.Net.Http.HttpClient])
                    $mockClient.Timeout | Should-Be ([System.TimeSpan]::FromMinutes(10))
                    $mockClient.DefaultRequestHeaders.UserAgent.ToString() | Should-Be 'SqlServerDsc'
                }
                finally
                {
                    $mockClient.Dispose()
                }
            }
        }
    }

    Context 'When the server returns a redirect' {
        AfterEach {
            $mockCleanupSteps = [ordered] @{
                Response   = { if ($null -ne $mockResponse) { $mockResponse.Dispose() } }
                Reader     = { if ($null -ne $mockReader) { $mockReader.Dispose() } }
                Connection = { if ($null -ne $mockConnection) { $mockConnection.Close() } }
                Listener   = { if ($null -ne $mockListener) { $mockListener.Stop() } }
                Client     = { if ($null -ne $mockClient) { $mockClient.Dispose() } }
            }

            $mockCleanupErrors = foreach ($mockStep in $mockCleanupSteps.GetEnumerator())
            {
                try
                {
                    & $mockStep.Value
                }
                catch
                {
                    '{0} cleanup failed. {1}' -f $mockStep.Key, $_.Exception.Message
                }
            }

            if ($mockCleanupErrors)
            {
                throw ($mockCleanupErrors -join [System.Environment]::NewLine)
            }
        }

        It 'Should return the original status and location for the caller to validate' {
            $mockConnection = $null
            $mockReader = $null
            $mockResponse = $null
            $mockClient = $null
            $mockListener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
            $mockClient = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                New-SqlServerUpdateHttpClient
            }

            $mockClient.Timeout = [System.TimeSpan]::FromSeconds(5)
            $mockListener.Start()
            $mockAccept = $mockListener.AcceptTcpClientAsync()
            $mockRequest = $mockClient.GetAsync("http://127.0.0.1:$($mockListener.LocalEndpoint.Port)/start")

            $mockAccept.Wait($mockClient.Timeout) | Should-BeTrue
            $mockConnection = $mockAccept.GetAwaiter().GetResult()
            # Fail a second connection immediately if the client follows the redirect.
            $mockListener.Stop()
            $mockListener = $null

            $mockStream = $mockConnection.GetStream()
            $mockStream.ReadTimeout = 5000
            $mockReader = [System.IO.StreamReader]::new($mockStream)
            do
            {
                $mockHeader = $mockReader.ReadLine()
            } while (-not [System.String]::IsNullOrEmpty($mockHeader))

            $mockReply = "HTTP/1.1 302 Found`r`nLocation: /next`r`nContent-Length: 0`r`nConnection: close`r`n`r`n"
            $mockBytes = [System.Text.Encoding]::ASCII.GetBytes($mockReply)
            $mockStream.Write($mockBytes, 0, $mockBytes.Length)

            $mockResponse = $mockRequest.GetAwaiter().GetResult()
            $mockResponse.StatusCode | Should-Be ([System.Net.HttpStatusCode]::Found)
            $mockResponse.Headers.Location.OriginalString | Should-Be '/next'
        }
    }
}
