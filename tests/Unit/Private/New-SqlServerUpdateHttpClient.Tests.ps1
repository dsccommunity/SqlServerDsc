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
        It 'Should return the original status and location for the caller to validate' {
            $mockListener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
            $mockConnection = $null
            $mockReader = $null
            $mockResponse = $null
            $mockClient = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                New-SqlServerUpdateHttpClient
            }

            try
            {
                $mockClient.Timeout = [System.TimeSpan]::FromSeconds(5)
                $mockListener.Start()
                $mockAccept = $mockListener.AcceptTcpClientAsync()
                $mockRequest = $mockClient.GetAsync("http://127.0.0.1:$($mockListener.LocalEndpoint.Port)/start")

                $mockAccept.Wait($mockClient.Timeout) | Should-BeTrue
                $mockConnection = $mockAccept.GetAwaiter().GetResult()
                # Fail a second connection immediately if the client follows the redirect.
                $mockListener.Stop()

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
            finally
            {
                if ($mockResponse)
                {
                    $mockResponse.Dispose()
                }

                if ($mockReader)
                {
                    $mockReader.Dispose()
                }

                if ($mockConnection)
                {
                    $mockConnection.Close()
                }

                $mockListener.Stop()
                $mockClient.Dispose()
            }
        }
    }
}
