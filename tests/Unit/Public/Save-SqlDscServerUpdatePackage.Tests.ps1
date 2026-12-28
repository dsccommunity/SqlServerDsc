[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Save-SqlDscServerUpdatePackage' {

    It 'Should have two parameter sets' {
        (Get-Command -Name 'Save-SqlDscServerUpdatePackage').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the documented parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'KB'
            MockExpectedParameters = '-DestinationPath <string> -KB <string> [-SourceCredential <pscredential>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'Url'
            MockExpectedParameters = '-DestinationPath <string> -Url <uri> [-SourceCredential <pscredential>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Save-SqlDscServerUpdatePackage').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockParameterSet.ToString() | Should-Be $MockExpectedParameters
    }

    It 'Should select KB as the default parameter set' {
        (Get-Command -Name 'Save-SqlDscServerUpdatePackage').DefaultParameterSet | Should-Be 'KB'
    }

    Context 'When previewing the download' {
        It 'Should leave the directory empty' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'Update.exe'
            $null = Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath $mockFilePath -Force -WhatIf

            @(Get-ChildItem -LiteralPath $TestDrive -Force).Count | Should-Be 0
        }
    }

    Context 'When the download returns an update for a different KB' {
        BeforeAll {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockUnexpectedPath = Join-Path -Path $TestDrive -ChildPath 'unexpected.exe'
            & $mockHelperPath -Path $mockUnexpectedPath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            Mock -CommandName Invoke-SqlServerUpdateWebRequest -MockWith {
                if ($OutFile)
                {
                    Copy-Item -LiteralPath $mockUnexpectedPath -Destination $OutFile
                    return
                }

                [PSCustomObject] @{ Content = '' }
            }
        }

        It 'Should preserve the existing file and clean up its temporary download' {
            $mockDestination = Join-Path -Path $TestDrive -ChildPath 'approved.exe'
            Set-Content -LiteralPath $mockDestination -Value 'previous cached update'
            $mockUrl = 'https://downloads.example.com/SQLServer2022-KB5022375-x64.exe'

            $null = {
                Save-SqlDscServerUpdatePackage -DestinationPath $mockDestination -Url $mockUrl -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSDSSUP0003,Save-SqlDscServerUpdatePackage'

            Get-Content -LiteralPath $mockDestination | Should-Be 'previous cached update'
            @(Get-ChildItem -LiteralPath $TestDrive -Directory -Force).Count | Should-Be 0
        }
    }

    Context 'When the URL uses embedded credentials' {
        It 'Should reject the URL without putting its credentials in the error' {
            $mockDestination = Join-Path -Path $TestDrive -ChildPath 'approved.exe'
            $mockUrl = 'https://user:password123@downloads.example.com/update.exe?token=secret123'

            $mockError = {
                Save-SqlDscServerUpdatePackage -DestinationPath $mockDestination -Url $mockUrl -Force
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSDSSUP0004,Save-SqlDscServerUpdatePackage'

            $mockError.Exception.Message.Contains('password123') | Should-BeFalse
            $mockError.Exception.Message.Contains('secret123') | Should-BeFalse
            $mockError.TargetObject | Should-Be 'Url'
            Test-Path -LiteralPath $mockDestination | Should-BeFalse
        }
    }

    Context 'When Microsoft provides the signed executable and its checksum' -Skip:([System.Environment]::OSVersion.Platform -ne 'Win32NT') {
        BeforeAll {
            $mockPackageHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockWorkbookHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerBuildReference.ps1'
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'download-source.exe'
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            & $mockPackageHelper -Path $mockPackagePath -Version '16.0.4100.1' -KB '5010001' -BuildLabel 'qfe-cu10'
            & $mockWorkbookHelper -Path $mockWorkbookPath

            $mockDigest = Get-FileHash -LiteralPath $mockPackagePath -Algorithm 'SHA256'
            $mockHashBytes = @(for ($mockIndex = 0; $mockIndex -lt $mockDigest.Hash.Length; $mockIndex += 2)
                {
                    [System.Convert]::ToByte($mockDigest.Hash.Substring($mockIndex, 2), 16)
                })
            $mockSha256 = [System.Convert]::ToBase64String($mockHashBytes)

            Mock -CommandName Invoke-SqlServerUpdateWebRequest -MockWith {
                if ($OutFile)
                {
                    Copy-Item -LiteralPath $mockPackagePath -Destination $OutFile
                    return
                }

                if ($Uri.Host -eq 'aka.ms')
                {
                    return [PSCustomObject] @{
                        RawContentStream = [System.IO.MemoryStream]::new(
                            [System.IO.File]::ReadAllBytes($mockWorkbookPath)
                        )
                    }
                }

                if ($Uri.AbsolutePath -eq '/Search.aspx')
                {
                    return [PSCustomObject] @{
                        Content = "<a id='11111111-2222-3333-4444-555555555555_link'>SQL Server update</a>"
                    }
                }

                return [PSCustomObject] @{
                    Content = @"
downloadInformation[0].files[0].url = 'https://catalog.s.download.windowsupdate.com/sqlserver2022-kb5010001-x64.exe';
downloadInformation[0].files[0].sha256 = '$mockSha256';
"@
                }
            }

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

        It 'Should replace the previous file with the exact verified build' {
            $mockDestination = Join-Path -Path $TestDrive -ChildPath 'approved.exe'
            Set-Content -LiteralPath $mockDestination -Value 'previous cached update'

            $mockSavedFile = Save-SqlDscServerUpdatePackage -DestinationPath $mockDestination -KB 'KB5010001' -Force -ErrorAction 'Stop' -WarningAction 'Stop'

            Should-HaveType -Actual $mockSavedFile -Expected ([System.IO.FileInfo])
            $mockSavedFile.FullName | Should-Be $mockDestination
            (Get-FileHash -LiteralPath $mockDestination -Algorithm 'SHA256').Hash | Should-Be $mockDigest.Hash
            @(Get-ChildItem -LiteralPath $TestDrive -Directory -Force).Count | Should-Be 0
        }
    }
}
