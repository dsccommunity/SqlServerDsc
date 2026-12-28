<#
    .SYNOPSIS
        Unit test for DSC_SqlAGReplica DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAGReplica'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlAGReplica command metadata' {
    Context 'When checking Get-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'AvailabilityMode'
                MockExpectedValues = @('AsynchronousCommit', 'SynchronousCommit')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'ConnectionModeInPrimaryRole'
                MockExpectedValues = @('AllowAllConnections', 'AllowReadWriteConnections')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'ConnectionModeInSecondaryRole'
                MockExpectedValues = @(
                    'AllowNoConnections'
                    'AllowReadIntentConnectionsOnly'
                    'AllowAllConnections'
                )
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'FailoverMode'
                MockExpectedValues = @('Automatic', 'Manual')
            }
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'SeedingMode'
                MockExpectedValues = @('Automatic', 'Manual')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Set-TargetResource'
                MockParameterName = 'BackupPriority'
                MockMinimum       = 0
                MockMaximum       = 100
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

                $mockValidateRange.MinRange | Should-Be $MockMinimum
                $mockValidateRange.MaxRange | Should-Be $MockMaximum
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'AvailabilityMode'
                MockExpectedValues = @('AsynchronousCommit', 'SynchronousCommit')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'ConnectionModeInPrimaryRole'
                MockExpectedValues = @('AllowAllConnections', 'AllowReadWriteConnections')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'ConnectionModeInSecondaryRole'
                MockExpectedValues = @(
                    'AllowNoConnections'
                    'AllowReadIntentConnectionsOnly'
                    'AllowAllConnections'
                )
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'FailoverMode'
                MockExpectedValues = @('Automatic', 'Manual')
            }
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'SeedingMode'
                MockExpectedValues = @('Automatic', 'Manual')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Test-TargetResource'
                MockParameterName = 'BackupPriority'
                MockMinimum       = 0
                MockMaximum       = 100
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

                $mockValidateRange.MinRange | Should-Be $MockMinimum
                $mockValidateRange.MaxRange | Should-Be $MockMaximum
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }
}

Describe 'SqlAGReplica\Get-TargetResource' {
    BeforeAll {
        $mockConnectSqlServer1 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server1'
            $mockServerObject.NetName = 'Server1'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 13
            }

            # Mock the availability group replicas
            $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica1.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica1.BackupPriority = 50
            $mockAvailabilityGroupReplica1.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica1.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server1:5022'
            $mockAvailabilityGroupReplica1.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica1.Name = 'Server1'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingConnectionUrl = 'TCP://Server1.domain.com:1433'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica1.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica2.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica2.BackupPriority = 50
            $mockAvailabilityGroupReplica2.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica2.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica2.EndpointUrl = 'TCP://Server2:5022'
            $mockAvailabilityGroupReplica2.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica2.Name = 'Server2'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingConnectionUrl = 'TCP://Server2.domain.com:1433'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica2.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica3.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica3.BackupPriority = 50
            $mockAvailabilityGroupReplica3.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica3.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica3.EndpointUrl = 'TCP://Server3:5022'
            $mockAvailabilityGroupReplica3.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica3.Name = 'Server3'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingConnectionUrl = 'TCP://Server3.domain.com:1433'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica3.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            # Mock the availability groups
            $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup1.Name = 'AG_AllServers'
            $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup1.LocalReplicaRole = 'Secondary'
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)

            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

            $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
            $mockEndpoint.EndpointType = 'DatabaseMirroring'
            $mockEndpoint.Protocol = @{
                TCP = @{
                    ListenerPort = 5022
                }
            }

            $mockServerObject.Endpoints.Add($mockEndpoint)

            return $mockServerObject
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer1
        Mock -CommandName New-SqlAvailabilityReplica
    }

    Context 'When the Availability Group Replica is absent' {
        It 'Should not return an Availability Group Replica' {
            InModuleScope -ScriptBlock {
                $getTargetResourceParameters = @{
                    Name                  = 'Server1'
                    AvailabilityGroupName = 'AbsentAG'
                    ServerName            = 'Server1'
                    InstanceName          = 'MSSQLSERVER'
                }

                $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                $getTargetResourceResult.AvailabilityGroupName | Should-Be 'AbsentAG'
                $getTargetResourceResult.AvailabilityMode | Should-BeFalsy
                $getTargetResourceResult.BackupPriority | Should-BeFalsy
                $getTargetResourceResult.ConnectionModeInPrimaryRole | Should-BeFalsy
                $getTargetResourceResult.ConnectionModeInSecondaryRole | Should-BeFalsy
                $getTargetResourceResult.EndpointUrl | Should-BeFalsy
                $getTargetResourceResult.EndpointPort | Should-Be 5022
                $getTargetResourceResult.Ensure | Should-Be 'Absent'
                $getTargetResourceResult.FailoverMode | Should-BeFalsy
                $getTargetResourceResult.Name | Should-Be 'Server1'
                $getTargetResourceResult.ReadOnlyRoutingConnectionUrl | Should-BeFalsy
                $getTargetResourceResult.ReadOnlyRoutingList | Should-BeFalsy
                $getTargetResourceResult.ServerName | Should-Be 'Server1'
                $getTargetResourceResult.InstanceName | Should-Be 'MSSQLSERVER'
                $getTargetResourceResult.EndpointHostName | Should-Be 'Server1'
                $getTargetResourceResult.SeedingMode | Should-BeFalsy
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Availability Group Replica is present' {
        It 'Should return an Availability Group Replica' {
            InModuleScope -ScriptBlock {
                $getTargetResourceParameters = @{
                    Name                  = 'Server1'
                    AvailabilityGroupName = 'AG_AllServers'
                    ServerName            = 'Server1'
                    InstanceName          = 'MSSQLSERVER'
                }

                $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                $getTargetResourceResult.AvailabilityGroupName | Should-Be 'AG_AllServers'
                $getTargetResourceResult.AvailabilityMode | Should-Be 'AsynchronousCommit'
                $getTargetResourceResult.BackupPriority | Should-Be 50
                $getTargetResourceResult.ConnectionModeInPrimaryRole | Should-Be 'AllowAllConnections'
                $getTargetResourceResult.ConnectionModeInSecondaryRole | Should-Be 'AllowNoConnections'
                $getTargetResourceResult.EndpointUrl | Should-Be 'TCP://Server1:5022'
                $getTargetResourceResult.EndpointPort | Should-Be 5022
                $getTargetResourceResult.Ensure | Should-Be 'Present'
                $getTargetResourceResult.FailoverMode | Should-Be 'Manual'
                $getTargetResourceResult.Name | Should-Be 'Server1'
                $getTargetResourceResult.ReadOnlyRoutingConnectionUrl | Should-Be 'TCP://Server1.domain.com:1433'
                $getTargetResourceResult.ReadOnlyRoutingList | Should-BeCollection @('Server1', 'Server2')
                $getTargetResourceResult.ServerName | Should-Be 'Server1'
                $getTargetResourceResult.InstanceName | Should-Be 'MSSQLSERVER'
                $getTargetResourceResult.EndpointHostName | Should-Be 'Server1'
                $getTargetResourceResult.SeedingMode | Should-Be ([Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual)
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlAGReplica\Set-TargetResource' {
    BeforeAll {
        $mockConnectSqlServer1 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server1'
            $mockServerObject.NetName = 'Server1'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 13
            }

            # Mock the availability group replicas
            $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica1.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica1.BackupPriority = 50
            $mockAvailabilityGroupReplica1.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica1.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server1:5022'
            $mockAvailabilityGroupReplica1.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica1.Name = 'Server1'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingConnectionUrl = 'TCP://Server1.domain.com:1433'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica1.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica2.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica2.BackupPriority = 50
            $mockAvailabilityGroupReplica2.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica2.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica2.EndpointUrl = 'TCP://Server2:5022'
            $mockAvailabilityGroupReplica2.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica2.Name = 'Server2'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingConnectionUrl = 'TCP://Server2.domain.com:1433'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica2.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica3.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica3.BackupPriority = 50
            $mockAvailabilityGroupReplica3.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica3.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica3.EndpointUrl = 'TCP://Server3:5022'
            $mockAvailabilityGroupReplica3.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica3.Name = 'Server3'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingConnectionUrl = 'TCP://Server3.domain.com:1433'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica3.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            # Mock the availability groups
            $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup1.Name = 'AG_AllServers'
            $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup1.LocalReplicaRole = 'Secondary'
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

            $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
            $mockEndpoint.EndpointType = 'DatabaseMirroring'
            $mockEndpoint.Protocol = @{
                TCP = @{
                    ListenerPort = 5022
                }
            }

            $mockServerObject.Endpoints.Add($mockEndpoint)

            return $mockServerObject
        }

        $mockConnectSqlServer2 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server2'
            $mockServerObject.NetName = 'Server2'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 13
            }

            #region Mock the availability group replicas
            $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica1.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica1.BackupPriority = 50
            $mockAvailabilityGroupReplica1.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica1.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server1:5022'
            $mockAvailabilityGroupReplica1.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica1.Name = 'Server1'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingConnectionUrl = 'TCP://Server1.domain.com:1433'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica1.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica2.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica2.BackupPriority = 50
            $mockAvailabilityGroupReplica2.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica2.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica2.EndpointUrl = 'TCP://Server2:5022'
            $mockAvailabilityGroupReplica2.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica2.Name = 'Server2'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingConnectionUrl = 'TCP://Server2.domain.com:1433'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica2.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica3.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica3.BackupPriority = 50
            $mockAvailabilityGroupReplica3.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica3.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica3.EndpointUrl = 'TCP://Server3:5022'
            $mockAvailabilityGroupReplica3.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica3.Name = 'Server3'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingConnectionUrl = 'TCP://Server3.domain.com:1433'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica3.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual
            #endregion Mock the availability group replicas

            # Mock the availability groups
            $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup1.Name = 'AG_AllServers'
            $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup1.LocalReplicaRole = 'Primary'
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

            $mockAvailabilityGroup2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup2.Name = 'AG_PrimaryOnServer2'
            $mockAvailabilityGroup2.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup2.LocalReplicaRole = 'Primary'
            $mockAvailabilityGroup2.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup2.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup2)

            $mockAvailabilityGroup3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup3.Name = 'AG_PrimaryOnServer3'
            $mockAvailabilityGroup3.PrimaryReplicaServerName = 'Server3'
            $mockAvailabilityGroup3.LocalReplicaRole = 'Secondary'
            $mockAvailabilityGroup3.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup3.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup3)

            $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
            $mockEndpoint.EndpointType = 'DatabaseMirroring'
            $mockEndpoint.Protocol = @{
                TCP = @{
                    ListenerPort = 5022
                }
            }

            $mockServerObject.Endpoints.Add($mockEndpoint)

            return $mockServerObject
        }

        $mockConnectSqlServer3 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server3'
            $mockServerObject.NetName = 'Server3'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 13
            }

            #region Mock the availability group replicas
            $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica1.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica1.BackupPriority = 50
            $mockAvailabilityGroupReplica1.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica1.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server1:5022'
            $mockAvailabilityGroupReplica1.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica1.Name = 'Server1'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingConnectionUrl = 'TCP://Server1.domain.com:1433'
            $mockAvailabilityGroupReplica1.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica1.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica2.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica2.BackupPriority = 50
            $mockAvailabilityGroupReplica2.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica2.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica2.EndpointUrl = 'TCP://Server2:5022'
            $mockAvailabilityGroupReplica2.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica2.Name = 'Server2'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingConnectionUrl = 'TCP://Server2.domain.com:1433'
            $mockAvailabilityGroupReplica2.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica2.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            $mockAvailabilityGroupReplica3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockAvailabilityGroupReplica3.AvailabilityMode = 'AsynchronousCommit'
            $mockAvailabilityGroupReplica3.BackupPriority = 50
            $mockAvailabilityGroupReplica3.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockAvailabilityGroupReplica3.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockAvailabilityGroupReplica3.EndpointUrl = 'TCP://Server3:5022'
            $mockAvailabilityGroupReplica3.FailoverMode = 'Manual'
            $mockAvailabilityGroupReplica3.Name = 'Server3'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingConnectionUrl = 'TCP://Server3.domain.com:1433'
            $mockAvailabilityGroupReplica3.ReadOnlyRoutingList = @('Server1', 'Server2')
            $mockAvailabilityGroupReplica3.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual
            #endregion Mock the availability group replicas

            # Mock the availability groups
            $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup1.Name = 'AG_AllServers'
            $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup1.LocalReplicaRole = 'Secondary'
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

            $mockAvailabilityGroup2 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup2.Name = 'AG_PrimaryOnServer2'
            $mockAvailabilityGroup2.PrimaryReplicaServerName = 'Server2'
            $mockAvailabilityGroup2.LocalReplicaRole = 'Secondary'
            $mockAvailabilityGroup2.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup2.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup2)

            $mockAvailabilityGroup3 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
            $mockAvailabilityGroup3.Name = 'AG_PrimaryOnServer3'
            $mockAvailabilityGroup3.PrimaryReplicaServerName = 'Server3'
            $mockAvailabilityGroup3.LocalReplicaRole = 'Primary'
            $mockAvailabilityGroup3.AvailabilityReplicas.Add($mockAvailabilityGroupReplica2)
            $mockAvailabilityGroup3.AvailabilityReplicas.Add($mockAvailabilityGroupReplica3)
            $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup3)

            # Mock the mirroring endpoint if required
            $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
            $mockEndpoint.EndpointType = 'DatabaseMirroring'
            $mockEndpoint.Protocol = @{
                TCP = @{
                    ListenerPort = 5022
                }
            }

            $mockServerObject.Endpoints.Add($mockEndpoint)

            return $mockServerObject
        }

        Mock -CommandName Import-SqlDscPreferredModule

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $ServerName -eq 'Server1'
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $ServerName -eq 'Server2'
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer3 -ParameterFilter {
            $ServerName -eq 'Server3'
        }

        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
        }

        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
        }

        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith $mockConnectSqlServer3 -ParameterFilter {
            $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
        }

        Mock -CommandName Join-SqlAvailabilityGroup
        Mock -CommandName New-SqlAvailabilityReplica
        Mock -CommandName Test-ClusterPermissions
    }

    Context 'When the desired state is absent' {
        Context 'When the availability group exist' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica
                Mock -CommandName Remove-SqlAvailabilityReplica
            }

            It 'Should silently remove the availability group replica' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Absent'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When the removal of the availability group replica fails' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica
                Mock -CommandName Remove-SqlAvailabilityReplica -MockWith {
                    throw 'RemoveAvailabilityGroupReplicaFailed'
                }
            }

            It 'Should throw the correct error (RemoveAvailabilityGroupReplicaFailed)' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Absent'
                    }

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        ($script:localizedData.FailedRemoveAvailabilityGroupReplica -f $setTargetResourceParameters.Name, $setTargetResourceParameters.AvailabilityGroupName, $setTargetResourceParameters.InstanceName) + "*"
                    )
                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When HADR is not enabled' { # cSpell: disable-line
        BeforeAll {
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'ServerNotEnabled'
            $mockServerObject.NetName = 'ServerNotEnabled'
            $mockServerObject.IsHadrEnabled = $false
            $mockServerObject.ServiceName = 'MSSQLSERVER'

            Mock -CommandName Connect-SQL -MockWith {
                return $mockServerObject
            } -ParameterFilter {
                $ServerName -eq 'ServerNotEnabled'
            }
        }

        It 'Should throw the correct error' { # cSpell: disable-line
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name                  = 'ServerNotEnabled'
                    AvailabilityGroupName = 'AG_PrimaryOnServer2'
                    ServerName            = 'ServerNotEnabled'
                    InstanceName          = 'MSSQLSERVER'
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.HadrNotEnabled # cSpell: disable-line
                )

                $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'ServerNotEnabled'
            } -Scope It -Times 1

            Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
        }
    }

    Context 'When the database mirroring endpoint is absent' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'ServerWithoutEndpoint'
            $mockServerObject.NetName = 'ServerWithoutEndpoint'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'

            Mock -CommandName Connect-SQL -MockWith {
                return $mockServerObject
            } -ParameterFilter {
                $ServerName -eq 'ServerWithoutEndpoint'
            }
        }

        It 'Should throw the correct error' { # cSpell: disable-line
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name                  = 'ServerWithoutEndpoint'
                    AvailabilityGroupName = 'AG_PrimaryOnServer2'
                    ServerName            = 'ServerWithoutEndpoint'
                    InstanceName          = 'MSSQLSERVER'
                }

                $mockErrorRecord = Get-ObjectNotFoundRecord -Message (
                    $script:localizedData.DatabaseMirroringEndpointNotFound -f 'ServerWithoutEndpoint\MSSQLSERVER'
                )

                $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'ServerWithoutEndpoint'
            } -Scope It -Times 1

            Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
        }
    }

    Context 'When the desired state is present and the availability group is absent' {
        BeforeAll {
            Mock -CommandName Remove-SqlAvailabilityReplica
            Mock -CommandName Update-AvailabilityGroupReplica
        }

        It 'Should create the availability group replica' {
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name                          = 'Server1'
                    AvailabilityGroupName         = 'AG_PrimaryOnServer2'
                    ServerName                    = 'Server1'
                    InstanceName                  = 'MSSQLSERVER'
                    PrimaryReplicaServerName      = 'Server2'
                    PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                    Ensure                        = 'Present'
                    AvailabilityMode              = 'AsynchronousCommit'
                    BackupPriority                = 50
                    ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                    ConnectionModeInSecondaryRole = 'AllowNoConnections'
                    EndpointHostName              = 'Server1'
                    FailoverMode                  = 'Manual'
                    ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                    ReadOnlyRoutingList           = @('Server1', 'Server2')
                    SeedingMode                   = 'Manual'
                }

                $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'Server1'
            } -Scope It -Times 1

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'Server2'
            } -Scope It -Times 1

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'Server3'
            } -Scope It -Times 0

            Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
            } -Scope It -Times 0

            Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
            } -Scope It -Times 1

            Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
            } -Scope It -Times 0

            Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
        }

        Context 'When the endpoint hostname is not defined' {
            It 'Should create the availability group replica' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When primary replica server is incorrectly supplied and the availability group exists' {
            It 'Should create the availability group replica' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server3'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When the availability group replica fails to create' {
            BeforeAll {
                Mock -CommandName New-SqlAvailabilityReplica {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.FailedCreateAvailabilityGroupReplica -f 'Server1', 'AG_PrimaryOnServer2', 'MSSQLSERVER') + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When the availability group replica fails to join the availability group' {
            BeforeAll {
                Mock -CommandName Join-SqlAvailabilityGroup {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.FailedJoinAvailabilityGroup -f 'Server1', 'AG_PrimaryOnServer2', 'MSSQLSERVER') + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When the availability group does not exist on the primary replica' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'DoesNotExist'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-ObjectNotFoundRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.AvailabilityGroupNotFound -f 'DoesNotExist', 'MSSQLSERVER') + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When the desired state is present and the availability group is present' {
        Context 'When the availability group replica does not exist' {
            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'ReplicaNotFound'
                        AvailabilityGroupName         = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'ReplicaNotFound'
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-ObjectNotFoundRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.ReplicaNotFound -f 'ReplicaNotFound', 'AG_AllServers', 'MSSQLSERVER') + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
            }
        }

        Context 'When property <MockPropertyName> is not in desired state' -ForEach @(
            @{
                MockPropertyName  = 'AvailabilityMode'
                MockPropertyValue = 'SynchronousCommit'
            }
            @{
                MockPropertyName  = 'BackupPriority'
                MockPropertyValue = 60
            }
            @{
                MockPropertyName  = 'ConnectionModeInPrimaryRole'
                MockPropertyValue = 'AllowReadWriteConnections'
            }
            @{
                MockPropertyName  = 'ConnectionModeInSecondaryRole'
                MockPropertyValue = 'AllowReadIntentConnectionsOnly'
            }
            @{
                MockPropertyName  = 'FailoverMode'
                MockPropertyValue = 'Automatic'
            }
            @{
                MockPropertyName  = 'ReadOnlyRoutingConnectionUrl'
                MockPropertyValue = 'TCP://TestHost.domain.com:1433'
            }
            @{
                MockPropertyName  = 'ReadOnlyRoutingList'
                MockPropertyValue = @('Server2', 'Server1')
            }
            @{
                MockPropertyName  = 'EndpointHostName'
                MockPropertyValue = 'AnotherEndpointHostName'
            }
            @{
                MockPropertyName  = 'SeedingMode'
                MockPropertyValue = 'Automatic'
            }
        ) {
            BeforeAll {
                Mock -CommandName Remove-SqlAvailabilityReplica
                Mock -CommandName Update-AvailabilityGroupReplica
            }

            It 'Should set the property to the desired state' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'Server1'
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $setTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server3'
                } -Scope It -Times 0

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Join-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -ParameterFilter {
                    switch ($MockPropertyName)
                    {
                        # ReadOnlyRoutingList is an array, so we have to evaluate it differently.
                        'ReadOnlyRoutingList'
                        {
                            # Verifies the command passes the array in the correct order.
                            $AvailabilityGroupReplica.$MockPropertyName.Count -eq 2 -and
                            $AvailabilityGroupReplica.$MockPropertyName[0] -eq 'Server2' -and
                            $AvailabilityGroupReplica.$MockPropertyName[1] -eq 'Server1'

                            break
                        }

                        # EndpointHostName changes a different property name.
                        'EndpointHostName'
                        {
                            # Verifies the command passes the array in the correct order.
                            $AvailabilityGroupReplica.EndpointUrl -eq 'TCP://AnotherEndpointHostName:5022'

                            break
                        }

                        default
                        {
                            $AvailabilityGroupReplica.$MockPropertyName -eq $MockPropertyValue
                        }
                    }
                } -Scope It -Times 1
            }
        }

        Context 'When multiple properties are not in desired state' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica
            }

            It 'Should set all properties with one update' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'SynchronousCommit'
                        BackupPriority                = 60
                        ConnectionModeInPrimaryRole   = 'AllowReadWriteConnections'
                        ConnectionModeInSecondaryRole = 'AllowReadIntentConnectionsOnly'
                        EndpointHostName              = 'AnotherEndpointHostName'
                        FailoverMode                  = 'Automatic'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server2', 'Server1')
                        SeedingMode                   = 'Manual'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 1
            }
        }

        Context 'When AvailabilityMode and FailoverMode properties are not in desired state' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica
            }

            It 'Should set both properties with one update' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'SynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'Server1'
                        FailoverMode                  = 'Automatic'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = 'Manual'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 1
            }
        }

        Context 'When the endpoint port differ from the port in the replica''s endpoint URL' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica

                Mock -CommandName Connect-Sql -ParameterFilter {
                    $ServerName -eq 'Server10'
                } -MockWith {
                    # Mock the server object
                    $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                    $mockServerObject.Name = 'Server10'
                    $mockServerObject.NetName = 'Server10'
                    $mockServerObject.IsHadrEnabled = $true
                    $mockServerObject.ServiceName = 'MSSQLSERVER'

                    # Mock the availability group replicas
                    $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
                    $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server10:1234'
                    $mockAvailabilityGroupReplica1.Name = 'Server10'

                    # Mock the availability groups
                    $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroup1.Name = 'AG_AllServers'
                    $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server1'
                    $mockAvailabilityGroup1.LocalReplicaRole = 'Primary'
                    $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
                    $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

                    $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
                    $mockEndpoint.EndpointType = 'DatabaseMirroring'
                    $mockEndpoint.Protocol = @{
                        TCP = @{
                            ListenerPort = 5022
                        }
                    }

                    $mockServerObject.Endpoints.Add($mockEndpoint)

                    return $mockServerObject
                }
            }

            It 'Should set the replica''s endpoint URL to use the same port as the endpoint' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                  = 'Server10'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server10'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'
                        EndpointHostName      = 'Server10'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 1
            }
        }

        Context 'When the endpoint protocol differ from the protocol in the replica''s endpoint URL' {
            BeforeAll {
                Mock -CommandName Update-AvailabilityGroupReplica

                Mock -CommandName Connect-Sql -ParameterFilter {
                    $ServerName -eq 'Server10'
                } -MockWith {
                    # Mock the server object
                    $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                    $mockServerObject.Name = 'Server10'
                    $mockServerObject.NetName = 'Server10'
                    $mockServerObject.IsHadrEnabled = $true
                    $mockServerObject.ServiceName = 'MSSQLSERVER'

                    # Mock the availability group replicas
                    $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
                    $mockAvailabilityGroupReplica1.EndpointUrl = 'UDP://Server10:5022'
                    $mockAvailabilityGroupReplica1.Name = 'Server10'

                    # Mock the availability groups
                    $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroup1.Name = 'AG_AllServers'
                    $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server1'
                    $mockAvailabilityGroup1.LocalReplicaRole = 'Primary'
                    $mockAvailabilityGroup1.AvailabilityReplicas.Add($mockAvailabilityGroupReplica1)
                    $mockServerObject.AvailabilityGroups.Add($mockAvailabilityGroup1)

                    $mockEndpoint = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Endpoint
                    $mockEndpoint.EndpointType = 'DatabaseMirroring'
                    $mockEndpoint.Protocol = @{
                        TCP = @{
                            ListenerPort = 5022
                        }
                    }

                    $mockServerObject.Endpoints.Add($mockEndpoint)

                    return $mockServerObject
                }
            }

            It 'Should set the replica''s endpoint URL to use the same port as the endpoint' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                  = 'Server10'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server10'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'
                        EndpointHostName      = 'Server10'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlAGReplica\Test-TargetResource' {
    Context 'When the system is in the desired state' {
        Context 'When the Availability Replica should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Absent'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Ensure                = 'Absent'
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the Availability Replica should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'
                        EndpointPort          = '5022'
                        EndpointUrl           = 'TCP://Server1:5022'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the Availability Replica should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'
                        EndpointPort          = '5022'
                        EndpointUrl           = 'TCP://Server1:5022'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Ensure                = 'Absent'
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the Availability Replica should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Absent'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When enforcing the state shall happen only when the node is the active node' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'
                        EndpointPort          = '5022'
                        EndpointUrl           = 'TCP://Server1:5022'
                        IsActiveNode          = $false
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Ensure                  = 'Absent'
                        Name                    = 'Server1'
                        AvailabilityGroupName   = 'AG_AllServers'
                        ServerName              = 'Server1'
                        InstanceName            = 'MSSQLSERVER'
                        ProcessOnlyOnActiveNode = $true
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When property <MockPropertyName> is not in desired state' -ForEach @(
            @{
                MockPropertyName  = 'EndpointHostName'
                MockPropertyValue = 'Server2'
            }
            @{
                MockPropertyName  = 'AvailabilityMode'
                MockPropertyValue = 'SynchronousCommit'
            }
            @{
                MockPropertyName  = 'BackupPriority'
                MockPropertyValue = 60
            }
            @{
                MockPropertyName  = 'ConnectionModeInPrimaryRole'
                MockPropertyValue = 'AllowReadWriteConnections'
            }
            @{
                MockPropertyName  = 'ConnectionModeInSecondaryRole'
                MockPropertyValue = 'AllowReadIntentConnectionsOnly'
            }
            @{
                MockPropertyName  = 'FailoverMode'
                MockPropertyValue = 'Automatic'
            }
            @{
                MockPropertyName  = 'ReadOnlyRoutingConnectionUrl'
                MockPropertyValue = 'TCP://WrongHostname.domain.com:1433'
            }
            @{
                MockPropertyName  = 'ReadOnlyRoutingList'
                MockPropertyValue = @('Server2', 'Server1')
            }
            @{
                MockPropertyName  = 'SeedingMode'
                MockPropertyValue = 'Manual'
            }
        ) {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                          = 'Server1'
                        AvailabilityGroupName         = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        PrimaryReplicaServerName      = 'Server2'
                        PrimaryReplicaInstanceName    = 'MSSQLSERVER'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'Server1'
                        FailoverMode                  = 'Manual'
                        ReadOnlyRoutingConnectionUrl  = 'TCP://Server1.domain.com:1433'
                        ReadOnlyRoutingList           = @('Server1', 'Server2')
                        SeedingMode                   = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Automatic

                        # Read properties
                        EndpointPort                  = '5022'
                        EndpointUrl                   = 'TCP://Server1:5022'
                        IsActiveNode                  = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Name                    = 'Server1'
                        AvailabilityGroupName   = 'AG_AllServers'
                        ServerName              = 'Server1'
                        InstanceName            = 'MSSQLSERVER'
                        ProcessOnlyOnActiveNode = $true
                    }

                    $mockTestTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When endpoint port differ from the endpoint URL port' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'

                        # Read properties
                        EndpointPort          = '5022'
                        EndpointUrl           = 'TCP://Server1:1433'
                        IsActiveNode          = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Name                    = 'Server1'
                        AvailabilityGroupName   = 'AG_AllServers'
                        ServerName              = 'Server1'
                        InstanceName            = 'MSSQLSERVER'
                        ProcessOnlyOnActiveNode = $true
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When endpoint protocol differ from the endpoint URL protocol' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    @{
                        Name                  = 'Server1'
                        AvailabilityGroupName = 'AG_AllServers'
                        ServerName            = 'Server1'
                        InstanceName          = 'MSSQLSERVER'
                        Ensure                = 'Present'

                        # Read properties
                        EndpointPort          = '5022'
                        EndpointUrl           = 'UDP://Server1:5022'
                        IsActiveNode          = $true
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters = @{
                        Name                    = 'Server1'
                        AvailabilityGroupName   = 'AG_AllServers'
                        ServerName              = 'Server1'
                        InstanceName            = 'MSSQLSERVER'
                        ProcessOnlyOnActiveNode = $true
                    }

                    Test-TargetResource @mockTestTargetResourceParameters | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}
