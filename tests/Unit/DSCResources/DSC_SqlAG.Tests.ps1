<#
    .SYNOPSIS
        Unit test for DSC_SqlAG DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlAG'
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

Describe 'DSC_SqlAG command metadata' {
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
                MockParameterName  = 'AutomatedBackupPreference'
                MockExpectedValues = @('Primary', 'SecondaryOnly', 'Secondary', 'None')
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
                MockParameterName  = 'FailureConditionLevel'
                MockExpectedValues = @(
                    'OnServerDown'
                    'OnServerUnresponsive'
                    'OnCriticalServerErrors'
                    'OnModerateServerErrors'
                    'OnAnyQualifiedFailureCondition'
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
                MockParameterName  = 'AutomatedBackupPreference'
                MockExpectedValues = @('Primary', 'SecondaryOnly', 'Secondary', 'None')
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
                MockParameterName  = 'FailureConditionLevel'
                MockExpectedValues = @(
                    'OnServerDown'
                    'OnServerUnresponsive'
                    'OnCriticalServerErrors'
                    'OnModerateServerErrors'
                    'OnAnyQualifiedFailureCondition'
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

Describe 'SqlAG\Get-TargetResource' {
    BeforeAll {
        $mockConnectSqlServer1 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server1'
            $mockServerObject.NetName = 'Server1'
            $mockServerObject.DomainInstanceName = 'Server1'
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
            $mockAvailabilityGroup1.FailureConditionLevel = 'OnCriticalServerError'
            $mockAvailabilityGroup1.BasicAvailabilityGroup = $true
            $mockAvailabilityGroup1.DatabaseHealthTrigger = $true
            $mockAvailabilityGroup1.DtcSupportEnabled = $true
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
            $mockServerObject.DomainInstanceName = 'Server2'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 12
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
            $mockAvailabilityGroup1.FailureConditionLevel = 'OnCriticalServerError'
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

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $ServerName -eq 'Server1'
        }
        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $ServerName -eq 'Server2'
        }
    }

    Context 'When the Availability Group is absent' {
        It 'Should not return an Availability Group' {
            InModuleScope -ScriptBlock {
                $getTargetResourceParameters = @{
                    Name         = 'AbsentAG'
                    ServerName   = 'Server1'
                    InstanceName = 'MSSQLSERVER'
                }

                $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                $getTargetResourceResult.Name | Should-Be 'AbsentAG'
                $getTargetResourceResult.ServerName | Should-Be 'Server1'
                $getTargetResourceResult.InstanceName | Should-Be 'MSSQLSERVER'
                $getTargetResourceResult.Ensure | Should-Be 'Absent'
                $getTargetResourceResult.IsActiveNode | Should-BeTrue
                $getTargetResourceResult.AutomatedBackupPreference | Should-BeFalsy
                $getTargetResourceResultAvailabilityMode | Should-BeFalsy
                $getTargetResourceResultBackupPriority | Should-BeFalsy
                $getTargetResourceResultConnectionModeInPrimaryRole | Should-BeFalsy
                $getTargetResourceResultConnectionModeInSecondaryRole | Should-BeFalsy
                $getTargetResourceResultFailureConditionLevel | Should-BeFalsy
                $getTargetResourceResultFailoverMode | Should-BeFalsy
                $getTargetResourceResultHealthCheckTimeout | Should-BeFalsy
                $getTargetResourceResultEndpointURL | Should-BeFalsy
                $getTargetResourceResultEndpointPort | Should-BeFalsy
                $getTargetResourceResultEndpointHostName | Should-BeFalsy
                $getTargetResourceResultVersion | Should-BeFalsy
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }

    Context 'When the Availability Group is present' {
        Context 'When SQL server version is 13 and higher' {
            It 'Should return an Availability Group' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.Name | Should-Be 'AG_AllServers'
                    $getTargetResourceResult.ServerName | Should-Be 'Server1'
                    $getTargetResourceResult.InstanceName | Should-Be 'MSSQLSERVER'
                    $getTargetResourceResult.Ensure | Should-Be 'Present'
                    $getTargetResourceResult.IsActiveNode | Should-Be 'True'
                    $getTargetResourceResult.AutomatedBackupPreference | Should-Be 'Secondary'
                    $getTargetResourceResult.AvailabilityMode | Should-Be 'AsynchronousCommit'
                    $getTargetResourceResult.BackupPriority | Should-Be 50
                    $getTargetResourceResult.ConnectionModeInPrimaryRole | Should-Be 'AllowAllConnections'
                    $getTargetResourceResult.ConnectionModeInSecondaryRole | Should-Be 'AllowNoConnections'
                    $getTargetResourceResult.FailureConditionLevel | Should-Be 'OnCriticalServerError'
                    $getTargetResourceResult.FailoverMode | Should-Be 'Manual'
                    $getTargetResourceResult.HealthCheckTimeout | Should-BeFalsy
                    $getTargetResourceResult.EndpointURL | Should-Be 'TCP://Server1:5022'
                    $getTargetResourceResult.EndpointPort | Should-Be 5022
                    $getTargetResourceResult.EndpointHostName | Should-Be 'Server1'
                    $getTargetResourceResult.BasicAvailabilityGroup | Should-Be 'True'
                    $getTargetResourceResult.DatabaseHealthTrigger | Should-Be 'True'
                    $getTargetResourceResult.DtcSupportEnabled | Should-Be 'True'
                    $getTargetResourceResult.Version | Should-Be 13
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
        Context 'When SQL server version is 12' {
            It 'Should return an Availability Group' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server2'
                        InstanceName = 'MSSQLSERVER'
                    }

                    $getTargetResourceResult = Get-TargetResource @getTargetResourceParameters

                    $getTargetResourceResult.Name | Should-Be 'AG_AllServers'
                    $getTargetResourceResult.ServerName | Should-Be 'Server2'
                    $getTargetResourceResult.InstanceName | Should-Be 'MSSQLSERVER'
                    $getTargetResourceResult.Ensure | Should-Be 'Present'
                    $getTargetResourceResult.IsActiveNode | Should-Be 'True'
                    $getTargetResourceResult.AutomatedBackupPreference | Should-Be 'Secondary'
                    $getTargetResourceResult.AvailabilityMode | Should-Be 'AsynchronousCommit'
                    $getTargetResourceResult.BackupPriority | Should-Be 50
                    $getTargetResourceResult.ConnectionModeInPrimaryRole | Should-Be 'AllowAllConnections'
                    $getTargetResourceResult.ConnectionModeInSecondaryRole | Should-Be 'AllowNoConnections'
                    $getTargetResourceResult.FailureConditionLevel | Should-Be 'OnCriticalServerError'
                    $getTargetResourceResult.FailoverMode | Should-Be 'Manual'
                    $getTargetResourceResult.HealthCheckTimeout | Should-BeFalsy
                    $getTargetResourceResult.EndpointURL | Should-Be 'TCP://Server2:5022'
                    $getTargetResourceResult.EndpointPort | Should-Be 5022
                    $getTargetResourceResult.EndpointHostName | Should-Be 'Server2'
                    $getTargetResourceResult.BasicAvailabilityGroup | Should-BeFalsy
                    $getTargetResourceResult.DatabaseHealthTrigger | Should-BeFalsy
                    $getTargetResourceResult.DtcSupportEnabled | Should-BeFalsy
                    $getTargetResourceResult.Version | Should-Be 12
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlAG\Set-TargetResource' {
    BeforeAll {
        $mockConnectSqlServer1 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server1'
            $mockServerObject.NetName = 'Server1'
            $mockServerObject.DomainInstanceName = 'Server1'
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
            $mockAvailabilityGroup1.BasicAvailabilityGroup = $true
            $mockAvailabilityGroup1.DatabaseHealthTrigger = $true
            $mockAvailabilityGroup1.DtcSupportEnabled = $true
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
            $mockServerObject.DomainInstanceName = 'Server2'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 12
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
            $mockAvailabilityGroup1.BasicAvailabilityGroup = $true
            $mockAvailabilityGroup1.DatabaseHealthTrigger = $true
            $mockAvailabilityGroup1.DtcSupportEnabled = $true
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

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $ServerName -eq 'Server1'
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $ServerName -eq 'Server2'
        }

        # Pester 6 no longer falls through to the real command when no -ParameterFilter
        # matches. When the availability group's primary replica is the connected server,
        # the real Get-PrimaryReplicaServerObject returns the passed-in ServerObject, so
        # add a default mock that reproduces that for any unmatched call.
        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith {
            return $ServerObject
        }

        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
        }

        Mock -CommandName Get-PrimaryReplicaServerObject -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
        }

        Mock -CommandName Test-ClusterPermissions
    }
    Context 'When the desired state is Absent' {
        BeforeAll {
            Mock -CommandName Remove-SqlAvailabilityGroup
        }
        Context 'When the availability group exists' {
            It 'Should silently remove the availability group' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server2'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Absent'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlAvailabilityGroup -Exactly -Scope It -Times 1
            }
        }

        Context 'When the availability group exists but the current server is not primary' {
            It 'Should throw the correct error (NotPrimaryReplica)' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Absent'
                    }

                    $mockErrorMessage = Get-InvalidOperationRecord -Message ($script:localizedData.NotPrimaryReplica -f $setTargetResourceParameters.ServerName, $setTargetResourceParameters.Name, 'Server2')

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Remove-SqlAvailabilityGroup -Exactly -Scope It -Times 0
            }

        }

        Context 'When the removal of the availability group replica fails' {
            BeforeAll {
                Mock -CommandName Remove-SqlAvailabilityGroup -MockWith {
                    throw 'FailedRemoveAvailabilityGroup'
                }
            }

            It 'Should throw the correct error (FailedRemoveAvailabilityGroup)' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server2'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Absent'
                    }

                    $mockErrorMessage = Get-InvalidOperationRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                    ($script:localizedData.FailedRemoveAvailabilityGroup -f $setTargetResourceParameters.Name, $setTargetResourceParameters.InstanceName) + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorMessage
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Remove-SqlAvailabilityGroup -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When HADR is not enabled' {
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

        It 'Should throw the correct error (HadrNotEnabled)' { # cSpell: disable-line
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name         = 'AG_PrimaryOnServer2'
                    ServerName   = 'ServerNotEnabled'
                    InstanceName = 'MSSQLSERVER'
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $script:localizedData.HadrNotEnabled # cSpell: disable-line
                )

                $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'ServerNotEnabled'
            } -Scope It -Times 1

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

        It 'Should throw the correct error (DatabaseMirroringEndpointNotFound)' {
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name         = 'AG_PrimaryOnServer2'
                    ServerName   = 'ServerWithoutEndpoint'
                    InstanceName = 'MSSQLSERVER'
                }

                $mockErrorRecord = Get-ObjectNotFoundRecord -Message (
                    $script:localizedData.DatabaseMirroringEndpointNotFound -f 'ServerWithoutEndpoint\MSSQLSERVER'
                )

                $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                $ServerName -eq 'ServerWithoutEndpoint'
            } -Scope It -Times 1

        }
    }

    Context 'When the desired state is present and the availability group is absent' {
        BeforeAll {
            $mockReplicaObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
            $mockReplicaObject.AvailabilityMode = 'AsynchronousCommit'
            $mockReplicaObject.BackupPriority = 50
            $mockReplicaObject.ConnectionModeInPrimaryRole = 'AllowAllConnections'
            $mockReplicaObject.ConnectionModeInSecondaryRole = 'AllowNoConnections'
            $mockReplicaObject.EndpointUrl = 'TCP://Server1:5022'
            $mockReplicaObject.FailoverMode = 'Manual'
            $mockReplicaObject.Name = 'Server1'
            $mockReplicaObject.SeedingMode = [Microsoft.SqlServer.Management.Smo.AvailabilityReplicaSeedingMode]::Manual

            Mock -CommandName New-SqlAvailabilityReplica -MockWith {
                return $mockReplicaObject
            } -ParameterFilter {
                $Name -eq 'Server1'
            }
            Mock -CommandName Remove-SqlAvailabilityGroup
            Mock -CommandName New-SqlAvailabilityGroup
            Mock -CommandName Update-AvailabilityGroup
        }

        It 'Should create the availability group' {
            InModuleScope -ScriptBlock {
                $setTargetResourceParameters = @{
                    Name                          = 'AG_PrimaryOnServer2'
                    ServerName                    = 'Server1'
                    InstanceName                  = 'MSSQLSERVER'
                    Ensure                        = 'Present'
                    AvailabilityMode              = 'AsynchronousCommit'
                    BackupPriority                = 50
                    ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                    ConnectionModeInSecondaryRole = 'AllowNoConnections'
                    EndpointHostName              = 'Server1'
                    FailureConditionLevel         = 'OnServerUnresponsive'
                    FailoverMode                  = 'Manual'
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

            Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
            } -Scope It -Times 0

            Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
            } -Scope It -Times 0

            Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
            Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-SqlAvailabilityGroup -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 0
        }

        Context 'When the endpoint hostname is not defined' {
            It 'Should create the availability group replica' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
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

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityGRoup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 0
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
                        Name                          = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server2'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.FailedCreateAvailabilityGroupReplica -f $setTargetResourceParameters.ServerName, $setTargetResourceParameters.InstanceName) + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 1

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityGRoup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 0
            }
        }

        Context 'When the availability group fails to create' {
            BeforeAll {
                Mock -CommandName New-SqlAvailabilityGroup {
                    throw 'Mocked error'
                }
            }

            It 'Should throw the correct error' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'AG_PrimaryOnServer2'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = ''
                        FailoverMode                  = 'Manual'
                        SeedingMode                   = 'Manual'
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        # Adding wildcard at the end of string so Pester ignores additional messages in the error message (e.g. the string 'Mocked error')
                        ($script:localizedData.FailedCreateAvailabilityGroup -f $setTargetResourceParameters.Name, $setTargetResourceParameters.InstanceName) + '*'
                    )

                    $null = { Set-TargetResource @setTargetResourceParameters } | Should-Throw -ExceptionMessage $mockErrorRecord
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server1'
                } -Scope It -Times 1

                Should-Invoke -CommandName Connect-SQL -Exactly -ParameterFilter {
                    $ServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 0

                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Remove-SqlAvailabilityGRoup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When the desired state is present and the availability group is present' {
        Context 'When Availability Group property <MockPropertyName> is not in desired state' -ForEach @(
            @{
                MockPropertyName  = 'AutomatedBackupPreference'
                MockPropertyValue = 'None'
            }
            @{
                MockPropertyName  = 'FailureConditionLevel'
                MockPropertyValue = 'OnAnyQualifiedFailureCondition'
            }
            @{
                MockPropertyName  = 'HealthCheckTimeout'
                MockPropertyValue = 10
            }
            @{
                MockPropertyName  = 'BasicAvailabilityGroup'
                MockPropertyValue = $false
            }
            @{
                MockPropertyName  = 'DatabaseHealthTrigger'
                MockPropertyValue = $false
            }
            @{
                MockPropertyName  = 'DtcSupportEnabled'
                MockPropertyValue = $false
            }
        ) {
            BeforeAll {
                Mock -CommandName Remove-SqlAvailabilityGroup
                Mock -CommandName Update-AvailabilityGroup
                Mock -CommandName New-SqlAvailabilityReplica
                Mock -CommandName New-SqlAvailabilityGroup
                Mock -CommandName Update-AvailabilityGroupReplica
            }

            It 'Should set the property to the desired state' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'Server1'
                        FailoverMode                  = 'Manual'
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

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1


                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityGRoup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 0
            }
        }

        Context 'When Availability Group replica property <MockPropertyName> is not in desired state' -ForEach @(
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
                MockPropertyName  = 'EndpointHostName'
                MockPropertyValue = 'Server2'
            }
            @{
                MockPropertyName  = 'SeedingMode'
                MockPropertyValue = 'Automatic'
            }
        ) {
            BeforeAll {
                Mock -CommandName Remove-SqlAvailabilityGroup
                Mock -CommandName Update-AvailabilityGroup
                Mock -CommandName New-SqlAvailabilityReplica
                Mock -CommandName New-SqlAvailabilityGroup
                Mock -CommandName Update-AvailabilityGroupReplica
            }

            It 'Should set the property to the desired state' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $setTargetResourceParameters = @{
                        Name                          = 'AG_AllServers'
                        ServerName                    = 'Server1'
                        InstanceName                  = 'MSSQLSERVER'
                        Ensure                        = 'Present'
                        AvailabilityMode              = 'AsynchronousCommit'
                        BackupPriority                = 50
                        ConnectionModeInPrimaryRole   = 'AllowAllConnections'
                        ConnectionModeInSecondaryRole = 'AllowNoConnections'
                        EndpointHostName              = 'Server1'
                        FailoverMode                  = 'Manual'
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

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server1'
                } -Scope It -Times 0

                Should-Invoke -CommandName Get-PrimaryReplicaServerObject -Exactly -ParameterFilter {
                    $AvailabilityGroup.PrimaryReplicaServerName -eq 'Server2'
                } -Scope It -Times 1


                Should-Invoke -CommandName New-SqlAvailabilityReplica -Exactly -Scope It -Times 0
                Should-Invoke -CommandName New-SqlAvailabilityGroup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Remove-SqlAvailabilityGRoup -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Test-ClusterPermissions -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Update-AvailabilityGroup -Exactly -Scope It -Times 0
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
                    $mockServerObject.DomainInstanceName = 'Server10'

                    # Mock the availability group replicas
                    $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
                    $mockAvailabilityGroupReplica1.EndpointUrl = 'TCP://Server10:1234'
                    $mockAvailabilityGroupReplica1.Name = 'Server10'

                    # Mock the availability groups
                    $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroup1.Name = 'AG_AllServers'
                    $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server10'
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
                        Name             = 'AG_AllServers'
                        ServerName       = 'Server10'
                        InstanceName     = 'MSSQLSERVER'
                        Ensure           = 'Present'
                        EndpointHostName = 'Server10'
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
                    $mockServerObject.DomainInstanceName = 'Server10'

                    # Mock the availability group replicas
                    $mockAvailabilityGroupReplica1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityReplica
                    $mockAvailabilityGroupReplica1.EndpointUrl = 'UDP://Server10:5022'
                    $mockAvailabilityGroupReplica1.Name = 'Server10'

                    # Mock the availability groups
                    $mockAvailabilityGroup1 = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
                    $mockAvailabilityGroup1.Name = 'AG_AllServers'
                    $mockAvailabilityGroup1.PrimaryReplicaServerName = 'Server10'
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
                        Name             = 'AG_AllServers'
                        ServerName       = 'Server10'
                        InstanceName     = 'MSSQLSERVER'
                        Ensure           = 'Present'
                        EndpointHostName = 'Server10'
                    }

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Update-AvailabilityGroupReplica -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'SqlAG\Test-TargetResource' {
    BeforeAll {
        $mockConnectSqlServer1 = {
            # Mock the server object
            $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $mockServerObject.Name = 'Server1'
            $mockServerObject.NetName = 'Server1'
            $mockServerObject.DomainInstanceName = 'Server1'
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
            $mockAvailabilityGroup1.BasicAvailabilityGroup = $true
            $mockAvailabilityGroup1.DatabaseHealthTrigger = $true
            $mockAvailabilityGroup1.DtcSupportEnabled = $true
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
            $mockServerObject.DomainInstanceName = 'Server2'
            $mockServerObject.IsHadrEnabled = $true
            $mockServerObject.ServiceName = 'MSSQLSERVER'
            $mockServerObject.Version = @{
                Major = 12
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
            $mockAvailabilityGroup1.AutomatedBackupPreference = 'Secondary'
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

        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer1 -ParameterFilter {
            $ServerName -eq 'Server1'
        }
        Mock -CommandName Connect-SQL -MockWith $mockConnectSqlServer2 -ParameterFilter {
            $ServerName -eq 'Server2'
        }
    }
    Context 'When the system is in the desired state' {
        Context 'When the Availability Group should be absent' {
            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = @{
                        Name         = 'AbsentAG'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Absent'
                    }
                    Test-TargetResource @testTargetResourceParameters | Should-BeTrue
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Times 1
            }
        }
        Context 'When the Availability Group should be present' {
            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Present'
                    }
                    Test-TargetResource @testTargetResourceParameters | Should-BeTrue
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the Availability Group should be absent' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = @{
                        Name         = 'AG_AllServers'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                        Ensure       = 'Absent'
                    }
                    Test-TargetResource @testTargetResourceParameters | Should-BeFalse
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Times 1
            }
        }
        Context 'When the Availability Group should be present' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = @{
                        Name         = 'AbsentAG'
                        ServerName   = 'Server1'
                        InstanceName = 'MSSQLSERVER'
                    }
                    Test-TargetResource @testTargetResourceParameters | Should-BeFalse
                }
                Should-Invoke -CommandName Connect-SQL -Exactly -Times 1
            }
        }
    }

    Context 'When enforcing the state shall happen only when the node is the active node' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                @{
                    Name         = 'AG_AllServers'
                    ServerName   = 'Server1'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'
                    EndpointPort = '5022'
                    EndpointUrl  = 'TCP://Server1:5022'
                    IsActiveNode = $false
                }
            }
        }

        It 'Should return $true' {
            InModuleScope -ScriptBlock {
                $testTargetResourceParameters = @{
                    Ensure                  = 'Absent'
                    Name                    = 'AG_AllServers'
                    ServerName              = 'Server1'
                    InstanceName            = 'MSSQLSERVER'
                    ProcessOnlyOnActiveNode = $true
                }

                Test-TargetResource @testTargetResourceParameters | Should-BeTrue
            }

            Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
        }
    }

    Context 'When property <MockPropertyName> is not in desired state' -ForEach @(
        @{
            MockPropertyName  = 'AutomatedBackupPreference'
            MockPropertyValue = 'None'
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
            MockPropertyName  = 'FailureConditionLevel'
            MockPropertyValue = 'OnAnyQualifiedFailureCondition'
        }
        @{
            MockPropertyName  = 'FailoverMode'
            MockPropertyValue = 'Automatic'
        }
        @{
            MockPropertyName  = 'HealthCheckTimeout'
            MockPropertyValue = 10
        }
        @{
            MockPropertyName  = 'EndpointHostName'
            MockPropertyValue = 'Server2'
        }
        @{
            MockPropertyName  = 'BasicAvailabilityGroup'
            MockPropertyValue = $false
        }
        @{
            MockPropertyName  = 'DatabaseHealthTrigger'
            MockPropertyValue = $false
        }
        @{
            MockPropertyName  = 'DtcSupportEnabled'
            MockPropertyValue = $false
        }
        @{
            MockPropertyName  = 'SeedingMode'
            MockPropertyValue = 'Automatic'
        }
    ) {
        It 'Should return $false' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $testTargetResourceParameters = @{
                    Name                    = 'AG_AllServers'
                    ServerName              = 'Server1'
                    InstanceName            = 'MSSQLSERVER'
                    ProcessOnlyOnActiveNode = $true
                }

                $testTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                Test-TargetResource @testTargetResourceParameters | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Times 1
        }
    }
    Context 'When endpoint port differ from the endpoint URL port' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                @{
                    Name         = 'AG_AllServers'
                    ServerName   = 'Server1'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'

                    # Read properties
                    EndpointPort = '5022'
                    EndpointUrl  = 'TCP://Server1:1433'
                    IsActiveNode = $true
                }
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                $testTargetResourceParameters = @{
                    Name                    = 'AG_AllServers'
                    ServerName              = 'Server1'
                    InstanceName            = 'MSSQLSERVER'
                    ProcessOnlyOnActiveNode = $true
                }

                Test-TargetResource @testTargetResourceParameters | Should-BeFalse
            }

            Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
        }
    }

    Context 'When endpoint protocol differ from the endpoint URL protocol' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                @{
                    Name         = 'AG_AllServers'
                    ServerName   = 'Server1'
                    InstanceName = 'MSSQLSERVER'
                    Ensure       = 'Present'

                    # Read properties
                    EndpointPort = '5022'
                    EndpointUrl  = 'UDP://Server1:5022'
                    IsActiveNode = $true
                }
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                $testTargetResourceParameters = @{
                    Name                    = 'AG_AllServers'
                    ServerName              = 'Server1'
                    InstanceName            = 'MSSQLSERVER'
                    ProcessOnlyOnActiveNode = $true
                }

                Test-TargetResource @testTargetResourceParameters | Should-BeFalse
            }

            Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
        }
    }
}
