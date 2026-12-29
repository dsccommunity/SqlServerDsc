[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Script Analyzer does not recognize Pester test variables.')]
param ()

BeforeAll {
    $script:mockRemoveServiceCommand = $false

    if (-not (Get-Command -Name Get-Service -ErrorAction 'SilentlyContinue'))
    {
        function global:Get-Service
        {
            [CmdletBinding()]
            param
            (
                [Parameter()]
                [System.String]
                $Name
            )

            throw 'Get-Service is available only on Windows.'
        }

        $script:mockRemoveServiceCommand = $true
    }
}

AfterAll {
    if ($script:mockRemoveServiceCommand)
    {
        Remove-Item -LiteralPath 'Function:\Get-Service'
    }
}

Describe 'Get-SqlDscDatabaseEngineBuild' {
    It 'Should expose the local and connected server parameter sets' {
        $mockCommand = Get-Command -Name 'Get-SqlDscDatabaseEngineBuild'

        Should-BeCollection -Actual $mockCommand.ParameterSets.Name -Expected @('LocalInstance', 'ConnectedServer') -IgnoreOrder
        $mockCommand.DefaultParameterSet | Should-Be 'LocalInstance'
    }

    It 'Should have the correct parameters in <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'LocalInstance'
            MockExpectedSyntax   = '[-InstanceName <string>] [<CommonParameters>]'
            MockPipelineInputs   = @()
        }
        @{
            MockParameterSetName = 'ConnectedServer'
            MockExpectedSyntax   = '-ServerObject <Server> [<CommonParameters>]'
            MockPipelineInputs   = @('ServerObject')
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Get-SqlDscDatabaseEngineBuild').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }
        $mockActualInputs = @($mockParameterSet.Parameters |
            Where-Object -FilterScript { $_.ValueFromPipeline } |
            Select-Object -ExpandProperty Name)

        $mockParameterSet.ToString() | Should-Be $MockExpectedSyntax
        Should-BeCollection -Actual $mockActualInputs -Expected $MockPipelineInputs -IgnoreOrder
    }

    Context 'When the running build is available through SMO' {
        It 'Should detect a CU security release even if SMO omits the CU level' {
            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new('SQLHOST\SALES')
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)
            $mockServer.VersionString = '16.0.4140.3'
            $mockServer.ProductLevel = 'RTM'
            $mockServer.ConnectionContext.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductUpdateLevel')"] = 'CU14'
            $mockServer.ConnectionContext.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductBuildType')"] = 'GDR'

            $mockResult = $mockServer | Get-SqlDscDatabaseEngineBuild -ErrorAction 'Stop'

            $mockResult.ServicingBranch | Should-Be 'CumulativeUpdate'
            $mockResult.ProductUpdateLevel | Should-Be 'CU14'
            $mockResult.FieldSources.ProductUpdateLevel | Should-Be 'ServerProperty'
        }

        It 'Should preserve the CU branch and the observed GDR build type' {
            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new('SQLHOST\SALES')
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)
            $mockServer.InstanceName = 'SALES'
            $mockServer.VersionString = '16.0.4140.3'
            $mockServer.ProductLevel = 'RTM'
            $mockServer.ProductUpdateLevel = 'CU14'
            $mockServer.ConnectionContext.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductBuildType')"] = 'GDR'
            $mockServer.ConnectionContext.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductUpdateReference')"] = 'KB5042578'

            $mockResult = $mockServer | Get-SqlDscDatabaseEngineBuild -ErrorAction 'Stop'

            Should-HaveType -Actual $mockResult.Version -Expected ([System.Version])
            $mockResult.Version | Should-Be ([System.Version] '16.0.4140.3')
            $mockResult.InstanceName | Should-Be 'SALES'
            $mockResult.ProductUpdateLevel | Should-Be 'CU14'
            $mockResult.KB | Should-Be 'KB5042578'
            $mockResult.BuildType | Should-Be 'GDR'
            $mockResult.ServicingBranch | Should-Be 'CumulativeUpdate'
            $mockResult.Status | Should-Be 'Running'
            $mockResult.FieldSources.Version | Should-Be 'Smo'
            $mockResult.FieldSources.BuildType | Should-Be 'ServerProperty'
            $mockResult.FieldSources.ServicingBranch | Should-Be 'Inferred'
        }

        It 'Should distinguish the RTM, CU, GDR, and on-demand builds in one pipeline' {
            $mockBuilds = @(
                @{
                    Name = 'RTM'
                    Version = '16.0.1000.6'
                    UpdateLevel = $null
                    BuildType = [System.DBNull]::Value
                    Reference = [System.DBNull]::Value
                }
                @{
                    Name = 'CU'
                    Version = '16.0.4135.4'
                    UpdateLevel = 'CU14'
                    BuildType = $null
                    Reference = 'KB5038325'
                }
                @{
                    Name = 'GDR'
                    Version = '16.0.1125.1'
                    UpdateLevel = $null
                    BuildType = 'GDR'
                    Reference = '5042211'
                }
                @{
                    Name = 'OD'
                    Version = '16.0.1220.1'
                    UpdateLevel = $null
                    BuildType = 'OD'
                    Reference = $null
                }
            )
            $mockServers = foreach ($mockBuild in $mockBuilds)
            {
                $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new($mockBuild.Name)
                $mockConnection.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductBuildType')"] = $mockBuild.BuildType
                $mockConnection.MockExecuteScalarResults["SELECT SERVERPROPERTY('ProductUpdateReference')"] = $mockBuild.Reference
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)
                $mockServer.VersionString = $mockBuild.Version
                $mockServer.ProductLevel = 'RTM'
                $mockServer.ProductUpdateLevel = $mockBuild.UpdateLevel
                $mockServer
            }

            $mockResults = @($mockServers | Get-SqlDscDatabaseEngineBuild -ErrorAction 'Stop')

            Should-BeCollection -Actual $mockResults.ServicingBranch -Expected @('Rtm', 'CumulativeUpdate', 'Gdr', 'Unknown')
            $mockResults[0].InstanceName | Should-Be 'MSSQLSERVER'
            $mockResults[0].UnavailableFields | Should-ContainCollection 'KB'
            $mockResults[2].KB | Should-Be 'KB5042211'
            $mockResults[2].ProductUpdateReference | Should-Be '5042211'
            $mockResults[3].UnavailableFields | Should-ContainCollection 'ServicingBranch'
        }

        It 'Should report unverified version information' {
            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new('SQLHOST')
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)
            $mockServer.VersionString = '16.0.1000'
            $mockServer.ProductLevel = 'RTM'

            $mockResult = $mockServer | Get-SqlDscDatabaseEngineBuild -ErrorAction 'Stop'

            $mockResult.Version | Should-BeNull
            $mockResult.ServicingBranch | Should-Be 'Unknown'
            $mockResult.UnavailableFields | Should-ContainCollection 'Version'
        }
    }

    Context 'When an instance has no local registration' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
            Mock -CommandName Connect-SqlDscDatabaseEngine
        }

        It 'Should report that the instance is absent' {
            $mockResult = Get-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ErrorAction 'Stop'

            $mockResult.Status | Should-Be 'Absent'
            $mockResult.InstanceName | Should-Be 'Sales'
            $mockResult.Version | Should-BeNull
            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When a registered instance has a stopped service' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                [PSCustomObject] @{
                    InstanceName = 'Sales'
                    InstanceId   = 'MSSQL16.Sales'
                }
            }

            Mock -CommandName Get-Service -MockWith { [PSCustomObject] @{ Status = 'Stopped' } }
            Mock -CommandName Get-RegistryPropertyValue -MockWith { '16.0.4140.3' }
            Mock -CommandName Connect-SqlDscDatabaseEngine
        }

        It 'Should report the registered build and an unverified running build' {
            $mockResult = Get-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ErrorAction 'Stop'

            $mockResult.Status | Should-Be 'Stopped'
            $mockResult.InstanceId | Should-Be 'MSSQL16.Sales'
            $mockResult.RegisteredVersion | Should-Be ([System.Version] '16.0.4140.3')
            $mockResult.Version | Should-BeNull
            $mockResult.ServicingBranch | Should-Be 'Unknown'
            $mockResult.UnavailableFields | Should-ContainCollection 'Version'
            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }

    Context 'When registry access fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith { throw [System.UnauthorizedAccessException]::new('Access denied') }
            Mock -CommandName Connect-SqlDscDatabaseEngine
        }

        It 'Should report the access failure without starting a connection' {
            $null = {
                Get-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ErrorAction 'Stop'
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine
        }
    }
}
