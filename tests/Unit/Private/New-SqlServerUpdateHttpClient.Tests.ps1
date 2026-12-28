[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'New-SqlServerUpdateHttpClient' {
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

    Context 'When Windows PowerShell cannot load System.Net.Http' -Skip:($PSEdition -ne 'Desktop') {
        BeforeAll {
            Mock -CommandName Add-Type -ParameterFilter {
                $AssemblyName -contains 'System.Net.Http'
            } -MockWith {
                throw [System.IO.FileNotFoundException]::new('System.Net.Http assembly unavailable')
            }
        }

        It 'Should stop and report the assembly load failure' {
            InModuleScope -ScriptBlock {
                $null = {
                    Set-StrictMode -Version 1.0
                    New-SqlServerUpdateHttpClient
                } | Should-Throw -AllowNonTerminatingError -ExceptionType ([System.IO.FileNotFoundException])
            }
        }
    }
}
