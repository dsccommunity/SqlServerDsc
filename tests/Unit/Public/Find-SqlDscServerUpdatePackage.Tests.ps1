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

Describe 'Find-SqlDscServerUpdatePackage' {

    It 'Should have three parameter sets' {
        (Get-Command -Name 'Find-SqlDscServerUpdatePackage').ParameterSets.Count | Should-Be 3
    }

    It 'Should have the documented parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'Directory'
            MockExpectedParameters = '-Path <string> [-BuildReferencePath <string>] [-Version <version>] [-KB <string>] [-UpdateType <string>] [-SourceCredential <pscredential>] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'Workbook'
            MockExpectedParameters = '-BuildReferencePath <string> [-Version <version>] [-KB <string>] [-UpdateType <string>] [-SourceCredential <pscredential>] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'Online'
            MockExpectedParameters = '-Online [-Version <version>] [-KB <string>] [-UpdateType <string>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Find-SqlDscServerUpdatePackage').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockParameterSet.ToString() | Should-Be $MockExpectedParameters
    }

    It 'Should select Workbook as the default parameter set' {
        (Get-Command -Name 'Find-SqlDscServerUpdatePackage').DefaultParameterSet | Should-Be 'Workbook'
    }

    Context 'When a directory is empty' {
        It 'Should return no packages' {
            @(Find-SqlDscServerUpdatePackage -Path $TestDrive).Count | Should-Be 0
        }
    }

    Context 'When a build reference identifies neighboring revisions' {
        BeforeAll {
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            New-MockSqlServerBuildReference -Path $mockWorkbookPath
        }

        It 'Should distinguish releases that differ in the fourth component' {
            $mockPackage = Find-SqlDscServerUpdatePackage -BuildReferencePath $mockWorkbookPath -Version '16.0.4100.2'

            $mockPackage.KB | Should-Be 'KB5010002'
            $mockPackage.Version | Should-Be ([System.Version] '16.0.4100.2')
            $mockPackage.UpdateType | Should-Be 'CumulativeUpdateGdr'
            $mockPackage.Source | Should-Be 'Workbook'
        }

        It 'Should find neither release under a different KB' {
            $mockResult = @(Find-SqlDscServerUpdatePackage -BuildReferencePath $mockWorkbookPath -KB '5010003')

            $mockResult.Count | Should-Be 0
        }

        Context 'When Microsoft provides the same reference online' {
            BeforeAll {
                Mock -CommandName Invoke-SqlServerUpdateWebRequest -MockWith {
                    [PSCustomObject] @{
                        RawContentStream = [System.IO.MemoryStream]::new(
                            [System.IO.File]::ReadAllBytes($mockWorkbookPath)
                        )
                    }
                }
            }

            It 'Should report a release discovered online' {
                $mockPackage = Find-SqlDscServerUpdatePackage -Online -KB 'KB5010001' -UpdateType 'CumulativeUpdate'

                $mockPackage.Version | Should-Be ([System.Version] '16.0.4100.1')
                $mockPackage.Source | Should-Be 'Online'
            }

            It 'Should skip the lookup if Online is false' {
                $mockPackages = @(Find-SqlDscServerUpdatePackage -Online:$false)

                $mockPackages.Count | Should-Be 0
                Should-NotInvoke -CommandName Invoke-SqlServerUpdateWebRequest
            }
        }
    }

    Context 'When a directory contains an unrelated executable' {
        It 'Should find the SQL Server package without treating the other file as an error' {
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'sql-update.exe'
            $mockOtherPath = Join-Path -Path $TestDrive -ChildPath 'other.exe'
            New-MockSqlServerUpdateExecutable -Path $mockPackagePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'
            Set-Content -LiteralPath $mockOtherPath -Value 'other program'

            $mockPackages = @(Find-SqlDscServerUpdatePackage -Path $TestDrive)

            $mockPackages.Count | Should-Be 1
            $mockPackages[0].FilePath | Should-Be $mockPackagePath
        }
    }

    Context 'When directory discovery uses a credential-dependent workbook' {
        BeforeAll {
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'update.exe'
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            $mockCredential = [PSCredential]::new('WorkbookReader', [System.Security.SecureString]::new())
            Set-Content -LiteralPath $mockPackagePath -Value 'test'
            Mock -CommandName Get-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    KB = 'KB5010002'
                }
            }
        }

        It 'Should pass the workbook path and credential to package inspection' {
            $mockParameters = @{
                Path               = $TestDrive
                BuildReferencePath = $mockWorkbookPath
                SourceCredential   = $mockCredential
            }

            $mockResult = Find-SqlDscServerUpdatePackage @mockParameters

            $mockResult.KB | Should-Be 'KB5010002'
            Should-Invoke -CommandName Get-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It -ParameterFilter {
                $FilePath -eq $mockPackagePath -and $BuildReferencePath -eq $mockWorkbookPath -and
                    [object]::ReferenceEquals($SourceCredential, $mockCredential)
            }
        }
    }

    Context 'When a folder or workbook cannot be read' {
        It 'Should report a missing directory separately from an empty directory' {
            $mockFolder = Join-Path -Path $TestDrive -ChildPath 'missing-folder'
            $null = { Find-SqlDscServerUpdatePackage -Path $mockFolder } | Should-Throw -AllowNonTerminatingError
        }

        It 'Should report an invalid workbook' {
            $mockBadWorkbook = Join-Path -Path $TestDrive -ChildPath 'invalid.xlsx'
            Set-Content -LiteralPath $mockBadWorkbook -Value 'invalid workbook'
            $null = { Find-SqlDscServerUpdatePackage -BuildReferencePath $mockBadWorkbook } |
                Should-Throw -AllowNonTerminatingError
        }
    }
}
