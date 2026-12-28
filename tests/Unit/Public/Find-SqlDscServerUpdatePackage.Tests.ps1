[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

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
            $mockWorkbookHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerBuildReference.ps1'
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            & $mockWorkbookHelper -Path $mockWorkbookPath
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
                Mock -CommandName Invoke-WebRequest -MockWith {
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
                Should-NotInvoke -CommandName Invoke-WebRequest
            }
        }
    }

    Context 'When a directory contains an unrelated executable' {
        It 'Should find the SQL Server package without treating the other file as an error' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockPackagePath = Join-Path -Path $TestDrive -ChildPath 'sql-update.exe'
            $mockOtherPath = Join-Path -Path $TestDrive -ChildPath 'other.exe'
            & $mockHelperPath -Path $mockPackagePath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'
            Set-Content -LiteralPath $mockOtherPath -Value 'other program'

            $mockPackages = @(Find-SqlDscServerUpdatePackage -Path $TestDrive)

            $mockPackages.Count | Should-Be 1
            $mockPackages[0].FilePath | Should-Be $mockPackagePath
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
