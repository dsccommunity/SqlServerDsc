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
        It 'Should reject the file' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'not-a-package.exe'
            Set-Content -LiteralPath $mockFilePath -Value 'not a portable executable'

            $null = { Get-SqlDscServerUpdatePackage -FilePath $mockFilePath } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSDSSUP0001,Get-SqlDscServerUpdatePackage'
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
}
