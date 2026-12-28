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
}
