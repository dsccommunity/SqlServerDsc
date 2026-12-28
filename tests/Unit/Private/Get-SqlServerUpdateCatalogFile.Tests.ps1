[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlServerUpdateCatalogFile' {
    BeforeAll {
        Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -MockWith {
            throw 'Unexpected request in the catalog fixture.'
        }

        Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.PathAndQuery -eq '/Search.aspx?q=KB5022375' } -MockWith {
            [PSCustomObject] @{
                Content = '<a id="49bbd07f-ede9-4bf1-8add-5e542938813a_link">SQL Server update</a>'
            }
        }
    }

    Context 'When the catalog has one matching x64 executable' {
        BeforeAll {
            Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.AbsolutePath -eq '/DownloadDialog.aspx' } -MockWith {
                [PSCustomObject] @{
                    Content = @'
downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/SQLServer2022-KB5022375-x64.exe';
downloadInformation[0].files[0].sha256 = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=';
downloadInformation[0].files[1].url = 'https://catalog.s.download.windowsupdate.com/SQLServer2022-KB5038325-x64.exe';
downloadInformation[0].files[2].url = 'https://not.a.download.windowsupdate.com.invalid/SQLServer2022-KB5022375-x64.exe';
'@
                }
            }
        }

        It 'Should select the exact Microsoft package and return its checksum' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Get-SqlServerUpdateCatalogFile -KB 'KB5022375'

                $mockResult.Url.AbsoluteUri | Should-Be 'https://catalog.s.download.windowsupdate.com/SQLServer2022-KB5022375-x64.exe'
                $mockResult.Sha256 | Should-Be '000102030405060708090A0B0C0D0E0F101112131415161718191A1B1C1D1E1F'
            }
        }

        It 'Should omit the checksum for a different URL even if the KB has only one catalog file' -ForEach @(
            @{ MockUrl = 'https://mirror.example.com/SQLServer2022-KB5022375-x64.exe' }
            @{ MockUrl = 'https://catalog.s.download.windowsupdate.com/SQLServer2022-KB5022375-x64.exe?variant=other' }
        ) {
            InModuleScope -Parameters @{ MockUrl = $MockUrl } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Url $MockUrl -Optional | Should-BeNull
            }
        }
    }

    Context 'When Microsoft does not supply a checksum' {
        BeforeAll {
            Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.AbsolutePath -eq '/DownloadDialog.aspx' } -MockWith {
                [PSCustomObject] @{
                    Content = "downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/SQLServer2022-KB5022375-x64.exe';"
                }
            }
        }

        It 'Should return the package without a checksum' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Get-SqlServerUpdateCatalogFile -KB 'KB5022375'

                $mockResult.Url.Host | Should-Be 'catalog.s.download.windowsupdate.com'
                $mockResult.Sha256 | Should-BeNull
            }
        }
    }

    Context 'When two download paths for the same KB differ only by case' {
        BeforeAll {
            Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.AbsolutePath -eq '/DownloadDialog.aspx' } -MockWith {
                [PSCustomObject] @{
                    Content = @'
downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/Release/SQLServer2022-KB5022375-x64.exe';
downloadInformation[0].files[0].sha256 = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
downloadInformation[0].files[1].url = 'https://catalog.s.download.windowsupdate.com/release/SQLServer2022-KB5022375-x64.exe';
downloadInformation[0].files[1].sha256 = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=';
'@
                }
            }
        }

        It 'Should reject a KB-only lookup as ambiguous' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-SqlServerUpdateCatalogFile -KB 'KB5022375' } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSSUCF0001,Get-SqlServerUpdateCatalogFile'
            }
        }

        It 'Should return the checksum for the exact URL' {
            InModuleScope -ScriptBlock {
                $mockUrl = 'https://catalog.s.download.windowsupdate.com/release/SQLServer2022-KB5022375-x64.exe'
                Set-StrictMode -Version 1.0
                $mockResult = Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Url $mockUrl

                $mockResult.Sha256 | Should-Be '000102030405060708090A0B0C0D0E0F101112131415161718191A1B1C1D1E1F'
            }
        }
    }

    Context 'When multiple different executables match the KB' {
        It 'Should reject ambiguity even for an optional checksum' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Optional } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSSUCF0001,Get-SqlServerUpdateCatalogFile'
            }
        }
        BeforeAll {
            Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.AbsolutePath -eq '/DownloadDialog.aspx' } -MockWith {
                [PSCustomObject] @{
                    Content = @'
downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/first/SQLServer2022-KB5022375-x64.exe';
downloadInformation[0].files[0].sha256 = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
downloadInformation[0].files[1].url = 'https://catalog.s.download.windowsupdate.com/second/SQLServer2022-KB5022375-x64.exe';
downloadInformation[0].files[1].sha256 = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=';
'@
                }
            }
        }

        It 'Should fail without selecting an arbitrary file' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-SqlServerUpdateCatalogFile -KB 'KB5022375' } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSSUCF0001,Get-SqlServerUpdateCatalogFile'
            }
        }

        Context 'When a later catalog request fails' {
            BeforeAll {
                Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.PathAndQuery -eq '/Search.aspx?q=KB5022375' } -MockWith {
                    [PSCustomObject] @{
                        Content = @'
<a id="49bbd07f-ede9-4bf1-8add-5e542938813a_link">SQL Server update</a>
<a id="06d45f75-bbb1-44db-bcd4-440e3a9d372b_link">SQL Server update</a>
'@
                    }
                }

                Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter {
                    $Uri.AbsolutePath -eq '/DownloadDialog.aspx' -and $Body.updateIDs -match '06d45f75-bbb1-44db-bcd4-440e3a9d372b'
                } -MockWith {
                    $mockError = [System.Management.Automation.ErrorRecord]::new(
                        [System.Exception]::new('Catalog unavailable.'),
                        'ISSUWR0001,Invoke-SqlServerUpdateWebRequest',
                        [System.Management.Automation.ErrorCategory]::ConnectionError,
                        $Uri.Host
                    )

                    throw $mockError
                }
            }

            It 'Should still report the known ambiguity' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = { Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Optional } |
                        Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSSUCF0001,Get-SqlServerUpdateCatalogFile'
                }

                Should-Invoke -CommandName 'Invoke-SqlServerUpdateWebRequest' -Exactly -Times 1 -Scope It -ParameterFilter {
                    $Uri.AbsolutePath -eq '/DownloadDialog.aspx' -and $Body.updateIDs -match '06d45f75-bbb1-44db-bcd4-440e3a9d372b'
                }
            }

            It 'Should leave the checksum unavailable if the lookup fails before the selected URL is found' {
                InModuleScope -ScriptBlock {
                    $mockUrl = 'https://catalog.s.download.windowsupdate.com/third/SQLServer2022-KB5022375-x64.exe'
                    Set-StrictMode -Version 1.0
                    Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Url $mockUrl -Optional | Should-BeNull
                }
            }

            It 'Should keep the checksum for the selected URL even if a later request would fail' {
                InModuleScope -ScriptBlock {
                    $mockUrl = 'https://catalog.s.download.windowsupdate.com/second/SQLServer2022-KB5022375-x64.exe'
                    Set-StrictMode -Version 1.0
                    $mockResult = Get-SqlServerUpdateCatalogFile -KB 'KB5022375' -Url $mockUrl -Optional

                    $mockResult.Url.AbsoluteUri | Should-Be $mockUrl
                    $mockResult.Sha256 | Should-Be '000102030405060708090A0B0C0D0E0F101112131415161718191A1B1C1D1E1F'
                }
            }
        }
    }

    Context 'When the catalog has no matching releases' {
        It 'Should leave an optional checksum unavailable' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-SqlServerUpdateCatalogFile -KB 'KB9999999' -Optional | Should-BeNull
            }
        }
        BeforeAll {
            Mock -CommandName 'Invoke-SqlServerUpdateWebRequest' -ParameterFilter { $Uri.PathAndQuery -eq '/Search.aspx?q=KB9999999' } -MockWith {
                [PSCustomObject] @{
                    Content = '<p>There are no results for this search.</p>'
                }
            }
        }

        It 'Should report that the package is unavailable' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-SqlServerUpdateCatalogFile -KB 'KB9999999' } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSSUCF0001,Get-SqlServerUpdateCatalogFile'
            }
        }
    }
}
