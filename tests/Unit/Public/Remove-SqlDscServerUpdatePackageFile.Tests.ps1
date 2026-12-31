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

Describe 'Remove-SqlDscServerUpdatePackageFile' {

    It 'Should have one parameter set' {
        (Get-Command -Name 'Remove-SqlDscServerUpdatePackageFile').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the documented parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-FilePath] <string> [[-SourceCredential] <pscredential>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Remove-SqlDscServerUpdatePackageFile').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockParameterSet.ToString() | Should-Be $MockExpectedParameters
    }

    It 'Should accept a file path by value through the pipeline' {
        $mockPipelineParameters = @(
            (Get-Command -Name 'Remove-SqlDscServerUpdatePackageFile').ParameterSets[0].Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected @('FilePath')
    }

    Context 'When the file is a different executable' {
        It 'Should preserve the file' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'NotAnUpdate.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'not an update'

            $null = { Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'RSDSSUPF0001,Remove-SqlDscServerUpdatePackageFile'
            Get-Content -LiteralPath $mockFilePath | Should-Be 'not an update'
            Test-Path -LiteralPath "$mockFilePath.lock" | Should-BeFalse
        }
    }

    Context 'When another operation holds the package lock' {
        BeforeAll {
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith { return $true }
        }

        It 'Should skip verification and preserve the package and the lock' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'approved.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'approved package'
            Set-Content -LiteralPath "$mockFilePath.lock" -Value 'existing lock'

            $null = { Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'USSUPL0001,Remove-SqlDscServerUpdatePackageFile'

            Should-NotInvoke -CommandName Test-SqlDscServerUpdatePackage
            Get-Content -LiteralPath $mockFilePath | Should-Be 'approved package'
            Get-Content -LiteralPath "$mockFilePath.lock" | Should-Be 'existing lock'
        }
    }

    Context 'When withdrawing an approved package' {
        BeforeAll {
            Mock -CommandName Test-SqlDscServerUpdatePackage -MockWith {
                return Test-Path -LiteralPath "$FilePath.lock"
            }
            Mock -CommandName Remove-Item -MockWith {
                Test-Path -LiteralPath "$LiteralPath.lock" | Should-BeTrue
            }
        }

        It 'Should hold the destination lock from verification through deletion' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'approved.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'approved package'

            Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -ErrorAction 'Stop'

            Should-Invoke -CommandName Remove-Item -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockFilePath
            }
            Test-Path -LiteralPath "$mockFilePath.lock" | Should-BeFalse
        }
    }

    Context 'When the specified update is missing' {
        It 'Should leave other files unchanged' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'missing.exe'
            $mockOtherPath = Join-Path -Path $TestDrive -ChildPath 'other.exe'
            Set-Content -LiteralPath $mockOtherPath -Value 'keep this file'

            Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -ErrorAction 'Stop'

            Get-Content -LiteralPath $mockOtherPath | Should-Be 'keep this file'
        }
    }

    Context 'When signature verification succeeds' {
        BeforeAll {
            if ([System.Environment]::OSVersion.Platform -eq 'Win32NT')
            {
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
            else
            {
                Mock -CommandName Test-SqlServerUpdatePublisher -MockWith { return $true }
            }
        }

        It 'Should preserve the selected package during a preview' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'synthetic.exe'
            New-MockSqlServerUpdateExecutable -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -WhatIf -ErrorAction 'Stop'

            Test-Path -LiteralPath $mockFilePath | Should-BeTrue
        }

        It 'Should remove the selected package and leave the directory available' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'synthetic.exe'
            New-MockSqlServerUpdateExecutable -Path $mockFilePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'
            $mockSiblingPath = Join-Path -Path $TestDrive -ChildPath 'sibling.exe'
            $mockSiblingContents = 'Keep this file.'
            Set-Content -LiteralPath $mockSiblingPath -Value $mockSiblingContents -NoNewline

            Remove-SqlDscServerUpdatePackageFile -FilePath $mockFilePath -Force -ErrorAction 'Stop'

            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
            Test-Path -LiteralPath $TestDrive -PathType 'Container' | Should-BeTrue
            Get-Content -LiteralPath $mockSiblingPath -Raw | Should-Be $mockSiblingContents
        }
    }
}
