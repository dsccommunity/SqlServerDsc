[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeAll {
    $mockHelperPath = "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1"
    $script:mockTestHelper = Import-Module -Name $mockHelperPath -PassThru -ErrorAction 'Stop'
}

AfterAll {
    if ($script:mockTestHelper)
    {
        Remove-Module -ModuleInfo $script:mockTestHelper -Force
    }
}

Describe 'Test-SqlDscServerUpdatePackage' {

    It 'Should have one parameter set' {
        (Get-Command -Name 'Test-SqlDscServerUpdatePackage').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the documented parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-FilePath] <string> [[-BuildReferencePath] <string>] [[-SourceCredential] <pscredential>] [[-KB] <string>] [[-Url] <uri>] [[-Version] <version>] [[-UpdateType] <string>] [-Online] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Test-SqlDscServerUpdatePackage').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockParameterSet.ToString() | Should-Be $MockExpectedParameters
    }

    It 'Should accept a file path by value through the pipeline' {
        $mockPipelineParameters = @(
            (Get-Command -Name 'Test-SqlDscServerUpdatePackage').ParameterSets[0].Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected @('FilePath')
    }

    Context 'When a file is missing' {
        It 'Should return false' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'Missing.exe'
            Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -ErrorAction 'Stop' | Should-BeFalse
        }
    }

    Context 'When package validation uses a credential-dependent workbook' {
        BeforeAll {
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'update.exe'
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            $mockCredential = [PSCredential]::new('WorkbookReader', [System.Security.SecureString]::new())
            Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    KB = 'KB5010002'
                }
            }
            Mock -CommandName Test-SqlServerUpdatePublisher -MockWith { return $true }
        }

        It 'Should pass the workbook path and credential to package inspection' {
            $mockParameters = @{
                FilePath           = $mockPackagePath
                BuildReferencePath = $mockWorkbookPath
                SourceCredential   = $mockCredential
            }

            Test-SqlDscServerUpdatePackage @mockParameters | Should-BeTrue
            Should-Invoke -CommandName Get-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It -ParameterFilter {
                $FilePath -eq $mockPackagePath -and $BuildReferencePath -eq $mockWorkbookPath -and
                    [object]::ReferenceEquals($SourceCredential, $mockCredential)
            }
        }
    }

    Context 'When the file is a supported SQL Server update' {
        BeforeAll {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'synthetic.exe'
            New-MockSqlServerUpdateExecutable -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'
        }

        It 'Should return false for a different build without requiring signature validation' {
            Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -Version '16.0.4135.5' -ErrorAction 'Stop' |
                Should-BeFalse
        }

        It 'Should return false for a different KB' {
            Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -KB '5022375' -ErrorAction 'Stop' |
                Should-BeFalse
        }

        It 'Should return false for a URL that identifies a different release' {
            $mockUrl = 'https://downloads.example.com/SQLServer2022-KB5022375-x64.exe'
            Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -Url $mockUrl -ErrorAction 'Stop' |
                Should-BeFalse
        }

        It 'Should reject an unidentified URL' {
            $mockUrl = 'https://downloads.example.com/package.exe?secret=hidden'
            $null = { Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -Url $mockUrl -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'TSDSSUP0001,Test-SqlDscServerUpdatePackage'
        }

        Context 'When checking the selected URL online' {
            BeforeAll {
                Mock -CommandName Get-SqlServerUpdateCatalogFile -MockWith {
                    [PSCustomObject] @{ Sha256 = 'A' * 64 }
                }
                Mock -CommandName Test-SqlServerUpdatePublisher -MockWith { return $true }
            }

            It 'Should request the checksum for the exact URL and KB' {
                $mockUrl = 'https://catalog.s.download.windowsupdate.com/second/SQLServer2022-KB5038325-x64.exe'
                Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -Url $mockUrl -Online -ErrorAction 'Stop' | Should-BeTrue

                Should-Invoke -CommandName Get-SqlServerUpdateCatalogFile -Exactly -Times 1 -Scope It -ParameterFilter {
                    $KB -eq 'KB5038325' -and $Url.AbsoluteUri -eq $mockUrl -and $Optional
                }
            }
        }

        Context 'When Windows Authenticode validation is available' -Skip:([System.Environment]::OSVersion.Platform -ne 'Win32NT') {
            It 'Should reject an unsigned file' {
                Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -ErrorAction 'Stop' | Should-BeFalse
            }

            Context 'When the signature is valid but a program has a non-Microsoft signer' {
                BeforeAll {
                    Mock -CommandName Get-AuthenticodeSignature -MockWith {
                        [PSCustomObject] @{
                            Status = 'Valid'
                            SignerCertificate = [PSCustomObject] @{
                                Subject = 'CN=Example Corporation'
                                Issuer = 'CN=Example Code Signing CA 2'
                            }
                        }
                    }
                }

                It 'Should reject the publisher' {
                    Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -ErrorAction 'Stop' | Should-BeFalse
                }
            }

            Context 'When the Microsoft signature is valid' {
                BeforeAll {
                    Mock -CommandName Get-AuthenticodeSignature -MockWith {
                        [PSCustomObject] @{
                            Status = 'Valid'
                            SignerCertificate = [PSCustomObject] @{
                                Subject = 'CN=Microsoft Corporation'
                                Issuer = 'CN=Microsoft Code Signing PCA 2011'
                            }
                        }
                    }
                }

                It 'Should validate the package offline and report the unavailable checksum' {
                    $mockResult = @(
                        Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -KB '5038325' -ErrorAction 'Stop' 3>&1
                    )

                    $mockResult.Count | Should-Be 2
                    Should-HaveType -Actual $mockResult[0] -Expected ([System.Management.Automation.WarningRecord])
                    $mockResult[1] | Should-BeTrue
                }

                Context 'When Microsoft publishes a checksum for a different file' {
                    BeforeAll {
                        Mock -CommandName Invoke-SqlServerUpdateWebRequest -MockWith {
                            if ($Uri.AbsolutePath -eq '/Search.aspx')
                            {
                                return [PSCustomObject] @{
                                    Content = "<a id='11111111-2222-3333-4444-555555555555_link'>SQL Server update</a>"
                                }
                            }

                            return [PSCustomObject] @{
                                Content = @'
downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/sqlserver2022-kb5038325-x64.exe';
downloadInformation[0].files[0].sha256 = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
'@
                            }
                        }
                    }

                    It 'Should report a checksum mismatch and return false' {
                        $mockResult = @(Test-SqlDscServerUpdatePackage -FilePath $mockFilePath -Online 3>&1)

                        $mockResult.Count | Should-Be 2
                        Should-HaveType -Actual $mockResult[0] -Expected ([System.Management.Automation.WarningRecord])
                        $mockResult[1] | Should-BeFalse
                    }
                }
            }
        }
    }
}
