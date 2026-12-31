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

Describe 'Read-SqlServerUpdateBuildReference' {
    Context 'When a stream contains a supported workbook' {
        It 'Should return the versions and their update types' {
            $mockWorkbookPath = Join-Path -Path $TestDrive -ChildPath 'builds.xlsx'
            New-MockSqlServerBuildReference -Path $mockWorkbookPath
            $mockStream = [System.IO.File]::OpenRead($mockWorkbookPath)

            try
            {
                InModuleScope -Parameters @{ MockStream = $mockStream } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $mockReleases = @(Read-SqlServerUpdateBuildReference -Stream $MockStream -Source 'Workbook')

                    $mockReleases.Count | Should-Be 2
                    $mockReleases[0].Version | Should-Be ([System.Version] '16.0.4100.1')
                    $mockReleases[0].UpdateType | Should-Be 'CumulativeUpdate'
                    $mockReleases[1].Version | Should-Be ([System.Version] '16.0.4100.2')
                    $mockReleases[1].UpdateType | Should-Be 'CumulativeUpdateGdr'
                }
            }
            finally
            {
                $mockStream.Dispose()
            }
        }
    }

    Context 'When a stream is not a workbook' {
        It 'Should report the unsupported format' {
            $mockContent = [System.Text.Encoding]::UTF8.GetBytes('not a workbook')
            $mockStream = [System.IO.MemoryStream]::new($mockContent)

            try
            {
                InModuleScope -Parameters @{ MockStream = $mockStream } -ScriptBlock {
                    $null = {
                        Set-StrictMode -Version 1.0
                        Read-SqlServerUpdateBuildReference -Stream $MockStream -Source 'Workbook'
                    } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'RSSUBR0001,Read-SqlServerUpdateBuildReference'
                }
            }
            finally
            {
                $mockStream.Dispose()
            }
        }
    }
}
