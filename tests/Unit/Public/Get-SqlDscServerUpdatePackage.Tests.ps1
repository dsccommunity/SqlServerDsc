[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-SqlDscServerUpdatePackage' {

    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-SqlDscServerUpdatePackage').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the documented parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-FilePath] <string> [[-BuildReferencePath] <string>] [[-SourceCredential] <pscredential>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Get-SqlDscServerUpdatePackage').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockParameterSet.ToString() | Should-Be $MockExpectedParameters
    }

    It 'Should accept a file path by value through the pipeline' {
        $mockPipelineParameters = @(
            (Get-Command -Name 'Get-SqlDscServerUpdatePackage').ParameterSets[0].Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected @('FilePath')
    }

    Context 'When the file is a different executable' {
        BeforeAll {
            $mockLaterPath = Join-Path -Path $TestDrive -ChildPath 'later.exe'
            Mock -CommandName Get-SqlServerUpdateFileIdentity -MockWith { return $null }
        }

        It 'Should skip later files with ErrorAction Stop' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'not-a-package.exe'
            $null = { $mockFilePath, $mockLaterPath | Get-SqlDscServerUpdatePackage -ErrorAction 'Stop' } |
                Should-Throw -FullyQualifiedErrorId 'GSDSSUP0001,Get-SqlDscServerUpdatePackage'

            Should-Invoke -CommandName Get-SqlServerUpdateFileIdentity -Exactly -Times 1 -Scope It -ParameterFilter { $FilePath -eq $mockFilePath }
            Should-NotInvoke -CommandName Get-SqlServerUpdateFileIdentity -ParameterFilter { $FilePath -eq $mockLaterPath }
        }
    }

    Context 'When invalid and missing files precede a valid package' {
        It 'Should report both errors and inspect the valid package' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockInvalidPath = Join-Path -Path $TestDrive -ChildPath 'not-a-package.exe'
            $mockMissingPath = Join-Path -Path $TestDrive -ChildPath 'missing.exe'
            $mockValidPath = Join-Path -Path $TestDrive -ChildPath 'update.exe'
            Set-Content -LiteralPath $mockInvalidPath -Value 'not a portable executable'
            & $mockHelperPath -Path $mockValidPath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'

            $mockResult = @(
                $mockInvalidPath, $mockMissingPath, $mockValidPath | Get-SqlDscServerUpdatePackage -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            Should-HaveType -Actual $mockResult[0] -Expected ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSDSSUP0001,Get-SqlDscServerUpdatePackage'
            $mockResult[0].TargetObject | Should-Be $mockInvalidPath
            Should-HaveType -Actual $mockResult[1] -Expected ([System.Management.Automation.ErrorRecord])
            $mockResult[1].CategoryInfo.Category | Should-Be 'ObjectNotFound'
            $mockResult[1].TargetObject | Should-Be $mockMissingPath
            $mockResult[2].KB | Should-Be 'KB5038325'
            $mockResult[2].FilePath | Should-Be $mockValidPath
        }
    }

    Context 'When the file has embedded package metadata' {
        It 'Should read metadata from two renamed packages in one pipeline' {
            $mockHelperPath = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockCuPath = Join-Path -Path $TestDrive -ChildPath 'first.exe'
            $mockGdrPath = Join-Path -Path $TestDrive -ChildPath 'second.exe'
            & $mockHelperPath -Path $mockCuPath -Version '16.0.4135.4' -KB '5038325' -BuildLabel 'qfe-cu14'
            & $mockHelperPath -Path $mockGdrPath -Version '16.0.1125.1' -KB '5042211' -BuildLabel 'gdr'

            $mockPackages = @($mockCuPath, $mockGdrPath | Get-SqlDscServerUpdatePackage)

            $mockPackages.Count | Should-Be 2
            $mockPackages[0].KB | Should-Be 'KB5038325'
            $mockPackages[0].Version | Should-Be ([System.Version] '16.0.4135.4')
            $mockPackages[0].UpdateType | Should-Be 'CumulativeUpdate'
            $mockPackages[1].KB | Should-Be 'KB5042211'
            $mockPackages[1].ServicingBranch | Should-Be 'Gdr'
        }
    }

    Context 'When the embedded update type is unknown' {
        It 'Should preserve the unknown type until a workbook identifies the exact release' {
            $mockPackageHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockWorkbookHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerBuildReference.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'unknown.exe'
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            & $mockPackageHelper -Path $mockFilePath -Version '16.0.4100.2' -KB '5010002' -BuildLabel 'unrecognized'
            & $mockWorkbookHelper -Path $mockWorkbookPath

            $mockOffline = Get-SqlDscServerUpdatePackage -FilePath $mockFilePath
            $mockWithWorkbook = Get-SqlDscServerUpdatePackage -FilePath $mockFilePath -BuildReferencePath $mockWorkbookPath

            $mockOffline.UpdateType | Should-Be 'Unknown'
            $mockWithWorkbook.UpdateType | Should-Be 'CumulativeUpdateGdr'
        }
    }

    Context 'When the workbook has its own credential-dependent path' {
        BeforeAll {
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            $mockCredential = [PSCredential]::new('WorkbookReader', [System.Security.SecureString]::new())
            Mock -CommandName Find-SqlDscServerUpdatePackage -MockWith {
                [PSCustomObject] @{
                    UpdateType      = 'CumulativeUpdateGdr'
                    ServicingBranch = 'CumulativeUpdate'
                    UpdateLevel     = 'CU1'
                }
            }
        }

        It 'Should supply the credential during workbook discovery' {
            $mockPackageHelper = Join-Path -Path $PSScriptRoot -ChildPath '../../TestHelpers/New-TestSqlServerUpdateExecutable.ps1'
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'unknown.exe'
            & $mockPackageHelper -Path $mockFilePath -Version '16.0.4100.2' -KB '5010002' -BuildLabel 'unrecognized'
            $mockParameters = @{
                FilePath           = $mockFilePath
                BuildReferencePath = $mockWorkbookPath
                SourceCredential   = $mockCredential
            }

            $mockPackage = Get-SqlDscServerUpdatePackage @mockParameters

            $mockPackage.UpdateType | Should-Be 'CumulativeUpdateGdr'
            Should-Invoke -CommandName Find-SqlDscServerUpdatePackage -Exactly -Times 1 -Scope It -ParameterFilter {
                $BuildReferencePath -eq $mockWorkbookPath -and [object]::ReferenceEquals($SourceCredential, $mockCredential)
            }
        }
    }
}
