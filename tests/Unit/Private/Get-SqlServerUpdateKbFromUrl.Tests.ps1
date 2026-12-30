[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    $mockPackageUrls = @(
        @{
            MockUrl = 'https://download.microsoft.com/SQLServer2022-KB5022375-x64.exe'
        }
        @{
            MockUrl = 'https://catalog.s.download.windowsupdate.com/sqlserver2022-kb5022375-x64_0123456789abcdef0123456789abcdef01234567.exe'
        }
        @{
            MockUrl = 'https://download.microsoft.com/SQLServer2022%2DKB5022375-x64.exe?download=1'
        }
    )

    $mockUnsupportedUrls = @(
        @{ MockUrl = 'http://download.microsoft.com/SQLServer2022-KB5022375-x64.exe' }
        @{ MockUrl = 'https://user@download.microsoft.com/SQLServer2022-KB5022375-x64.exe' }
        @{ MockUrl = 'https://download.microsoft.com/SQLServer2022-KB5022375-x64.exe#fragment' }
        @{ MockUrl = 'https://download.microsoft.com/SQLServer2022-KB5022375-arm64.exe' }
        @{ MockUrl = 'https://download.microsoft.com/update.exe?KB5022375' }
        @{ MockUrl = '../SQLServer2022-KB5022375-x64.exe' }
    )
}

Describe 'Get-SqlServerUpdateKbFromUrl' {
    Context 'When the URL uses a supported executable filename' {
        It 'Should return the KB from <MockUrl>' -ForEach $mockPackageUrls {
            InModuleScope -Parameters @{ MockUrl = $MockUrl } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-SqlServerUpdateKbFromUrl -Url $MockUrl | Should-Be 'KB5022375'
            }
        }
    }

    Context 'When the URL does not identify a supported package' {
        It 'Should return no KB from <MockUrl>' -ForEach $mockUnsupportedUrls {
            InModuleScope -Parameters @{ MockUrl = $MockUrl } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-SqlServerUpdateKbFromUrl -Url $MockUrl | Should-BeNull
            }
        }
    }
}
