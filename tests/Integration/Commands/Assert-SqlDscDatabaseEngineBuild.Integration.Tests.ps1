[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Assert-SqlDscDatabaseEngineBuild' -Tag 'Integration_SQL2022_Servicing' -Skip:(-not $env:SQLSERVICING_INSTANCE) {
    Context 'When the isolated instance runs SQL Server 2022 RTM' {
        It 'Should accept the exact running build and branch without returning output' {
            $expected = @{
                InstanceName            = $env:SQLSERVICING_INSTANCE
                ExpectedVersion         = '16.0.1000.6'
                ExpectedServicingBranch = 'Rtm'
                ErrorAction             = 'Stop'
            }

            $result = Assert-SqlDscDatabaseEngineBuild @expected

            $result | Should-BeNull
        }

        It 'Should reject the CU1 build before installation' {
            $null = {
                Assert-SqlDscDatabaseEngineBuild -InstanceName $env:SQLSERVICING_INSTANCE -ExpectedVersion '16.0.4003.1' -ErrorAction 'Stop'
            } | Should-Throw -FullyQualifiedErrorId 'ASDDEB0002,Assert-SqlDscDatabaseEngineBuild'
        }
    }
}
