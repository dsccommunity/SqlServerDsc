[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Script Analyzer does not recognize Pester test variables.')]
param ()

Describe 'Get-SqlDscDatabaseEngineBuild' -Tag 'Integration_SQL2022_Servicing' -Skip:(-not $env:SQLSERVICING_INSTANCE) {
    Context 'When the isolated instance is running the SQL Server 2022 RTM build' {
        It 'Should report the same installed build from the local instance and its SMO connection' {
            $localBuild = Get-SqlDscDatabaseEngineBuild -InstanceName $env:SQLSERVICING_INSTANCE -ErrorAction 'Stop'
            $connectionParameters = @{
                InstanceName = $env:SQLSERVICING_INSTANCE
                ServerName   = Get-ComputerName -ErrorAction 'Stop'
                Protocol     = 'lpc'
                ErrorAction  = 'Stop'
            }
            $serverObject = Connect-SqlDscDatabaseEngine @connectionParameters

            try
            {
                $connectedBuild = $serverObject | Get-SqlDscDatabaseEngineBuild -ErrorAction 'Stop'

                $localBuild.Version | Should-Be ([System.Version] '16.0.1000.6')
                $localBuild.ProductLevel | Should-Be 'RTM'
                $localBuild.Status | Should-Be 'Running'
                $localBuild.IsClustered | Should-BeFalse
                $localBuild.ServicingBranch | Should-Be 'Rtm'
                $localBuild.KB | Should-BeNull
                $connectedBuild.InstanceName | Should-Be $localBuild.InstanceName
                $connectedBuild.Version | Should-Be $localBuild.Version
                $connectedBuild.ServicingBranch | Should-Be $localBuild.ServicingBranch
            }
            finally
            {
                Disconnect-SqlDscDatabaseEngine -ServerObject $serverObject -Confirm:$false -ErrorAction 'Stop'
            }
        }
    }
}
