<#
    .SYNOPSIS
        Unit test for DSC_SqlReplication DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceName = 'DSC_SqlReplication'

    $env:SqlServerDscCI = $true

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Unit'

    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '..\TestHelpers\CommonTestHelper.psm1')

    # Loading mocked classes
    Add-Type -Path (Join-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath 'Stubs') -ChildPath 'SMO.cs')

    # Load the correct SQL Module stub
    $script:stubModuleName = Import-SQLModuleStub -PassThru

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:dscResourceName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')

    Restore-TestEnvironment -TestEnvironment $script:testEnvironment

    # Unload the module being tested so that it doesn't impact any other tests.
    Get-Module -Name $script:dscResourceName -All | Remove-Module -Force

    # Unload the stub module.
    Remove-SqlModuleStub -Name $script:stubModuleName

    # Remove module common test helper.
    Get-Module -Name 'CommonTestHelper' -All | Remove-Module -Force

    Remove-Item -Path 'env:SqlServerDscCI'
}

Describe 'Production SQL Agent readiness' {
    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:agentConnection = [PSCustomObject] @{
                ServerInstance = 'publisher\INSTANCE'
                StatementTimeout = 42
                QueryCount = 0
                LastQuery = ''
                ObservedTimeout = 0
                StartingFlags = @(0)
                AgentXpsFlags = @(1)
                ServiceStatus = 4
                QueryError = $null
                MissingResult = $false
            }
            $script:agentConnection | Add-Member -MemberType ScriptMethod -Name ExecuteWithResults -Value {
                param ($Query)
                $this.LastQuery = $Query
                $this.ObservedTimeout = $this.StatementTimeout
                $index = [System.Math]::Min($this.QueryCount, $this.StartingFlags.Count - 1)
                $xpsIndex = [System.Math]::Min($this.QueryCount, $this.AgentXpsFlags.Count - 1)
                $this.QueryCount++
                if ($this.QueryError) { throw $this.QueryError }
                $result = [System.Data.DataSet]::new()
                if (-not $this.MissingResult)
                {
                    $table = $result.Tables.Add('Agent')
                    $null = $table.Columns.Add('ServiceStatus', [int])
                    $null = $table.Columns.Add('AgentXpsEnabled', [int])
                    $null = $table.Columns.Add('IsStarting', [int])
                    $null = $table.Rows.Add($this.ServiceStatus, $this.AgentXpsFlags[$xpsIndex], $this.StartingFlags[$index])
                }
                return ,$result
            }
        }
        Mock Start-Sleep {}
    }

    It 'Uses the existing publisher connection and returns immediately when Agent is ready' {
        InModuleScope -ScriptBlock {
            @(Wait-SqlReplicationAgent -ServerConnection $script:agentConnection).Count | Should-Be 0
            $script:agentConnection.QueryCount | Should-Be 1
            ($script:agentConnection.LastQuery -match 'master\.dbo\.xp_sqlagent_is_starting') | Should-BeTrue
            ($script:agentConnection.LastQuery -match 'master\.sys\.dm_server_services') | Should-BeTrue
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Selects only the Agent executable when the instance directory also contains sqlagent' {
        InModuleScope -ScriptBlock {
            Wait-SqlReplicationAgent -ServerConnection $script:agentConnection
            $predicate = [regex]::Match($script:agentConnection.LastQuery, "(?i)WHERE\s+LOWER\(\[filename\]\)\s+LIKE\s+N'([^']*)'")
            $predicate.Success | Should-BeTrue

            # For these literal paths and percent-only patterns, -like models SQL LIKE.
            $pattern = $predicate.Groups[1].Value.Replace('%', '*')
            $directory = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLAgentTest\MSSQL\Binn'
            foreach ($engine in @("$directory\sqlservr.exe", "`"$directory\sqlservr.exe`" -sSQLAgentTest"))
            {
                ($engine -like $pattern) | Should-BeFalse
            }

            foreach ($agent in @("$directory\SQLAGENT.EXE", "`"$directory\SQLAGENT.EXE`" -i SQLAgentTest"))
            {
                ($agent -like $pattern) | Should-BeTrue
            }
        }
    }

    It 'Waits through Running while Agent startup is still in progress' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.StartingFlags = @(1, 0)
            Wait-SqlReplicationAgent -ServerConnection $script:agentConnection
            $script:agentConnection.QueryCount | Should-Be 2
            Should-Invoke Start-Sleep -Exactly -Times 1
        }
    }

    It 'Should wait until Agent XPs is available before accepting readiness' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.AgentXpsFlags = @(0, 1)
            $script:agentConnection.StartingFlags = @([System.DBNull]::Value, 0)
            Set-StrictMode -Version 1.0
            Wait-SqlReplicationAgent -ServerConnection $script:agentConnection

            $script:agentConnection.QueryCount | Should-Be 2
            $script:agentConnection.StatementTimeout | Should-Be 42
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It
        }
    }

    It 'Should time out with XP availability details for persistently disabled XPs' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.AgentXpsFlags = @(0)
            $script:agentConnection.StartingFlags = @([System.DBNull]::Value)
            Set-StrictMode -Version 1.0
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection -TimeoutSeconds 0.05 -PollIntervalSeconds 0.01 } |
                Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*Agent XPs=0*'

            $script:agentConnection.StatementTimeout | Should-Be 42
        }
    }

    It 'Should reject a missing startup flag for a running Agent with XPs available' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.StartingFlags = @([System.DBNull]::Value)
            Set-StrictMode -Version 1.0
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection } | Should-Throw '*Agent*state*'

            $script:agentConnection.QueryCount | Should-Be 1
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Should reject an unknown Agent XPs flag without retrying' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.AgentXpsFlags = @(9)
            Set-StrictMode -Version 1.0
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection } | Should-Throw '*Agent*state*'

            $script:agentConnection.QueryCount | Should-Be 1
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 0 -Scope It
        }
    }

    It 'Observes an already-ready Agent with a two-second polling budget' {
        InModuleScope -ScriptBlock {
            Wait-SqlReplicationAgent -ServerConnection $script:agentConnection -TimeoutSeconds 2
            $script:agentConnection.QueryCount | Should-Be 1
            $script:agentConnection.ObservedTimeout | Should-Be 2
            $script:agentConnection.StatementTimeout | Should-Be 42
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Restores the existing connection statement timeout after a successful check' {
        InModuleScope -ScriptBlock {
            Wait-SqlReplicationAgent -ServerConnection $script:agentConnection
            ($script:agentConnection.ObservedTimeout -le 5) | Should-BeTrue
            $script:agentConnection.ObservedTimeout | Should-BeGreaterThan 0
            $script:agentConnection.StatementTimeout | Should-Be 42
        }
    }

    It 'Propagates inspection failures without retry and restores the connection timeout' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.QueryError = 'agent-inspection-denied'
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection } | Should-Throw '*agent-inspection-denied*'
            $script:agentConnection.QueryCount | Should-Be 1
            $script:agentConnection.StatementTimeout | Should-Be 42
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Should include the nested SQL error in the inspection error message' {
        InModuleScope -ScriptBlock {
            $mockSqlError = [System.InvalidOperationException]::new('SQL inspection rejected: diagnostic marker')
            $script:agentConnection.QueryError = [System.InvalidOperationException]::new(
                'An exception occurred while executing a Transact-SQL statement or batch.', $mockSqlError
            )
            $mockCaughtError = $null
            try
            {
                Wait-SqlReplicationAgent -ServerConnection $script:agentConnection
            }
            catch
            {
                $mockCaughtError = $_
            }

            # DSC's CIM boundary exposes the outer message, not the exception graph.
            $mockCaughtError.Exception.Message | Should-MatchString 'SQL inspection rejected: diagnostic marker'
            $script:agentConnection.QueryCount | Should-Be 1
            $script:agentConnection.StatementTimeout | Should-Be 42
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Rejects missing query results without retry' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.MissingResult = $true
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection } | Should-Throw '*Agent*state*'
            $script:agentConnection.QueryCount | Should-Be 1
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Rejects an unknown startup flag rather than treating it as ready' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.StartingFlags = @(9)
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection } | Should-Throw '*Agent*state*'
            $script:agentConnection.QueryCount | Should-Be 1
            Should-NotInvoke Start-Sleep
        }
    }

    It 'Times out for a stopped Agent even when its startup flag is clear' {
        InModuleScope -ScriptBlock {
            $script:agentConnection.ServiceStatus = 1
            { Wait-SqlReplicationAgent -ServerConnection $script:agentConnection -TimeoutSeconds 0.05 -PollIntervalSeconds 0.01 } |
                Should-Throw -ExceptionType ([System.TimeoutException])
            $script:agentConnection.QueryCount | Should-BeGreaterThan 0
            $script:agentConnection.StatementTimeout | Should-Be 42
        }
    }
}

Describe 'Production Agent wait before replication mutations' {
    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:agentEvents = [System.Collections.Generic.List[string]]::new()
            $script:agentReplication = [PSCustomObject] @{ IsDistributor = $false; IsPublisher = $false }
            $script:agentSetParameters = @{
                InstanceName = 'MSSQLSERVER'
                DistributorMode = 'Local'
                WorkingDirectory = 'C:\Temp'
                AdminLinkCredentials = [pscredential]::new('AdminLink', [securestring]::new())
            }
        }
        Mock Import-SqlDscPreferredModule {}
        Mock Get-SqlInstanceMajorVersion { '16' }
        Mock Get-SqlLocalServerName { 'PUBLISHER' }
        Mock New-ServerConnection { [PSCustomObject] @{ ServerInstance = $SqlServerName } }
        Mock New-ReplicationServer { & (Get-Module DSC_SqlReplication) { $script:agentReplication } }
        Mock Wait-SqlReplicationAgent {
            & (Get-Module DSC_SqlReplication) {
                param ($Target)
                $script:agentEvents.Add('wait:' + $Target)
            } $ServerConnection.ServerInstance
        }
        Mock New-DistributionDatabase {
            & (Get-Module DSC_SqlReplication) { $script:agentEvents.Add('database') }
            [PSCustomObject] @{}
        }
        Mock Install-LocalDistributor { & (Get-Module DSC_SqlReplication) { $script:agentEvents.Add('install-local') } }
        Mock Register-DistributorPublisher { & (Get-Module DSC_SqlReplication) { $script:agentEvents.Add('register') } }
        Mock Install-RemoteDistributor { & (Get-Module DSC_SqlReplication) { $script:agentEvents.Add('install-remote') } }
        Mock Uninstall-Distributor {}
    }

    It 'Waits on the local instance before constructing and installing distribution' {
        InModuleScope -ScriptBlock {
            Set-TargetResource @script:agentSetParameters
            ($script:agentEvents -join ',') | Should-Be 'wait:PUBLISHER,database,install-local,register'
        }
    }

    It 'Checks publisher and remote distributor before registering or installing either side' {
        InModuleScope -ScriptBlock {
            $script:agentSetParameters.DistributorMode = 'Remote'
            $script:agentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'
            Set-TargetResource @script:agentSetParameters
            ($script:agentEvents -join ',') | Should-Be 'wait:PUBLISHER,wait:DISTRIBUTOR\NAMED,register,install-remote'
        }
    }

    It 'Does not mutate distribution after a local readiness timeout' {
        Mock Wait-SqlReplicationAgent { throw [System.TimeoutException]::new('Agent startup timed out') }
        InModuleScope -ScriptBlock {
            { Set-TargetResource @script:agentSetParameters } | Should-Throw -ExceptionType ([System.TimeoutException])
            $script:agentEvents.Count | Should-Be 0
        }
        Should-NotInvoke New-DistributionDatabase
        Should-NotInvoke Install-LocalDistributor
        Should-NotInvoke Register-DistributorPublisher
    }

    It 'Does not mutate either side when remote Agent inspection is denied' {
        Mock Wait-SqlReplicationAgent { throw [System.UnauthorizedAccessException]::new('Agent inspection denied') } -ParameterFilter {
            $ServerConnection.ServerInstance -eq 'DISTRIBUTOR\NAMED'
        }
        InModuleScope -ScriptBlock {
            $script:agentSetParameters.DistributorMode = 'Remote'
            $script:agentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'
            { Set-TargetResource @script:agentSetParameters } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])
            ($script:agentEvents -join ',') | Should-Be 'wait:PUBLISHER'
        }
        Should-NotInvoke Register-DistributorPublisher
        Should-NotInvoke Install-RemoteDistributor
    }

    It 'Does not wait for a converged local distributor' {
        InModuleScope -ScriptBlock {
            $script:agentReplication.IsDistributor = $true
            Set-TargetResource @script:agentSetParameters
            $script:agentEvents.Count | Should-Be 0
        }
        Should-NotInvoke Wait-SqlReplicationAgent
    }

    It 'Does not wait for a converged remote publisher' {
        InModuleScope -ScriptBlock {
            $script:agentSetParameters.DistributorMode = 'Remote'
            $script:agentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'
            $script:agentReplication.IsPublisher = $true
            Set-TargetResource @script:agentSetParameters
        }
        Should-NotInvoke Wait-SqlReplicationAgent
        Should-NotInvoke Register-DistributorPublisher
    }

    It 'Does not require a running Agent to remove replication' {
        InModuleScope -ScriptBlock {
            $script:agentSetParameters.Ensure = 'Absent'
            $script:agentReplication.IsDistributor = $true
            Set-TargetResource @script:agentSetParameters
        }
        Should-NotInvoke Wait-SqlReplicationAgent
        Should-Invoke Uninstall-Distributor -Exactly -Times 1
    }
}

Describe 'Helper functions' {
    Context 'Get-SqlLocalServerName' {
        It 'Should return COMPUTERNAME given MSSQLSERVER' {
            InModuleScope -ScriptBlock {
                <#
                    Using helper function in DscResource.Common to get
                    correct hostname cross-plattform.
                #>
                $mockComputerName = Get-ComputerName

                Get-SqlLocalServerName -InstanceName MSSQLSERVER | Should-Be $mockComputerName
            }
        }

        It 'Should return COMPUTERNAME\InstanceName given InstanceName' {
            InModuleScope -ScriptBlock {
                <#
                    Using helper function in DscResource.Common to get
                    correct hostname cross-plattform.
                #>
                $mockComputerName = Get-ComputerName

                Get-SqlLocalServerName -InstanceName InstanceName | Should-Be "$($mockComputerName)\InstanceName"
            }
        }
    }
}

Describe 'The system is not in the desired state given Local distribution mode' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'MSSQLSERVER'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Local'
                WorkingDirectory = 'C:\Temp'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher = $false
                DistributionDatabase = ''
                DistributionServer = 'SERVERNAME'
                WorkingDirectory = ''
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'The system is not in the desired state' {
        Context 'Get method' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:result = Get-TargetResource @mockTestParameters
                }
            }

            It 'Get method calls Get-SqlInstanceMajorVersion with InstanceName = MSSQLSERVER' {
                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
            }

            It 'Get method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
                Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
            }

            It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
                Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
            }

            It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
                Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
            }

            It 'Get method does not call New-DistributionDatabase' {
                Should-Invoke -CommandName New-DistributionDatabase -Times 0
            }

            It 'Get method does not call Install-LocalDistributor' {
                Should-Invoke -CommandName Install-LocalDistributor -Times 0
            }

            It 'Get method does not call Install-RemoteDistributor' {
                Should-Invoke -CommandName Install-RemoteDistributor -Times 0
            }

            It 'Ger method does not call Register-DistributorPublisher' {
                Should-Invoke -CommandName Register-DistributorPublisher -Times 0
            }

            It 'Ger method does not call Uninstall-Distributor' {
                Should-Invoke -CommandName Uninstall-Distributor -Times 0
            }

            It 'Get method returns Ensure = Absent' {
                InModuleScope -ScriptBlock {
                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Get method returns InstanceName = ''MSSQLSERVER''' {
                InModuleScope -ScriptBlock {
                    $result.InstanceName | Should-Be $mockTestParameters.InstanceName
                }
            }

            It 'Get method returns DistributorMode as $null' {
                InModuleScope -ScriptBlock {
                    $result.DistributorMode | Should-BeFalsy
                }
            }

            It 'Get method returns DistributionDBName as $null' {
                InModuleScope -ScriptBlock {
                    $result.DistributionDBName | Should-BeFalsy
                }
            }

            It 'Get method returns RemoteDistributor as $null' {
                InModuleScope -ScriptBlock {
                    $result.RemoteDistributor | Should-BeFalsy
                }
            }

            It 'Get method returns WorkingDirectory as $null' {
                InModuleScope -ScriptBlock {
                    $result.WorkingDirectory | Should-BeFalsy
                }
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns false' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeFalse
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls New-DistributionDatabase with $DistributionDBName = distribution' {
            Should-Invoke -CommandName New-DistributionDatabase -ParameterFilter { $DistributionDBName -eq 'distribution' } -Times 1
        }

        It 'Set method calls Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -ParameterFilter { $ReplicationServer.DistributionServer -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -ParameterFilter { $PublisherName -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }
    }
}

Describe 'The system is not in the desired state given Remote distribution mode' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'INSTANCENAME'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Remote'
                RemoteDistributor = 'REMOTESERVER'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Present'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME\INSTANCENAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher = $false
                DistributionDatabase = ''
                DistributionServer = ''
                WorkingDirectory = ''
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'The system is not in the desired state' {
        Context 'Get method' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:result = Get-TargetResource @mockTestParameters
                }
            }

            It 'Get method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
            }

            It 'Get method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
                Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
            }

            It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
                Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
            }

            It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
                Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
            }

            It 'Get method does not call New-DistributionDatabase' {
                Should-Invoke -CommandName New-DistributionDatabase -Times 0
            }

            It 'Get method does not call Install-LocalDistributor' {
                Should-Invoke -CommandName Install-LocalDistributor -Times 0
            }

            It 'Get method does not call Install-RemoteDistributor' {
                Should-Invoke -CommandName Install-RemoteDistributor -Times 0
            }

            It 'Ger method does not call Register-DistributorPublisher' {
                Should-Invoke -CommandName Register-DistributorPublisher -Times 0
            }

            It 'Ger method does not call Uninstall-Distributor' {
                Should-Invoke -CommandName Uninstall-Distributor -Times 0
            }

            It 'Get method returns Ensure = Absent' {
                InModuleScope -ScriptBlock {
                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Get method returns InstanceName = ''INSTANCENAME''' {
                InModuleScope -ScriptBlock {
                    $result.InstanceName | Should-Be $mockTestParameters.InstanceName
                }
            }

            It 'Get method returns DistributorMode as $null' {
                InModuleScope -ScriptBlock {
                    $result.DistributorMode | Should-BeFalsy
                }
            }

            It 'Get method returns DistributionDBName as $null' {
                InModuleScope -ScriptBlock {
                    $result.DistributionDBName | Should-BeFalsy
                }
            }

            It 'Get method returns RemoteDistributor as $null' {
                InModuleScope -ScriptBlock {
                    $result.RemoteDistributor | Should-BeFalsy
                }
            }

            It 'Get method returns WorkingDirectory as $null' {
                InModuleScope -ScriptBlock {
                    $result.WorkingDirectory | Should-BeFalsy
                }
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns false' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeFalse
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = ''REMOTESERVER''' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'REMOTESERVER' } -Times 1
        }

        It 'Set method calls Register-DistributorPublisher with RemoteDistributor connection' {
            Should-Invoke -CommandName Register-DistributorPublisher -ParameterFilter {
                    $PublisherName -eq 'SERVERNAME\INSTANCENAME' `
                    -and $ServerConnection.ServerInstance -eq 'REMOTESERVER'
                } -Times 1
        }

        It 'Set method calls Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -ParameterFilter { $RemoteDistributor -eq 'REMOTESERVER' } -Times 1
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }
    }

    Context 'When calling the Set method with the ''Remote'' distributor mode, but does not provide the parameter RemoteDistributor' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockTestParameters.Remove('RemoteDistributor')
            }
        }

        It 'Should throw the correct error' {
            InModuleScope -ScriptBlock {
                $mockErrorMessage = '{0} (Parameter ''RemoteDistributor'')' -f $script:localizedData.NoRemoteDistributor

                { Set-TargetResource @mockTestParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
            }
        }
    }
}

Describe 'The system is in sync given Local distribution mode' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'MSSQLSERVER'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Local'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Present'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $true
                IsPublisher = $true
                DistributionDatabase = 'distribution'
                DistributionServer = 'SERVERNAME'
                WorkingDirectory = 'C:\temp'
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'Get method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:result = Get-TargetResource @mockTestParameters
            }
        }

        It 'Get method calls Get-SqlInstanceMajorVersion with InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Get method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Get method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Ger method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Ger method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }

        It 'Get method returns Ensure = Present' {
            InModuleScope -ScriptBlock {
                $result.Ensure | Should-Be 'Present'
            }
        }

        It 'Get method returns InstanceName = ''MSSQLSERVER''' {
            InModuleScope -ScriptBlock {
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Get method returns DistributorMode = ''Local''' {
            InModuleScope -ScriptBlock {
                $result.DistributorMode | Should-Be $mockTestParameters.DistributorMode
            }
        }

        It 'Get method returns DistributionDBName = ''distribution''' {
            InModuleScope -ScriptBlock {
                $result.DistributionDBName | Should-Be 'distribution'
            }
        }

        It 'Get method returns RemoteDistributor = ''SERVERNAME''' {
            InModuleScope -ScriptBlock {
                $result.RemoteDistributor | Should-Be 'SERVERNAME'
            }
        }

        It 'Get method returns WorkingDirectory = ''C:\temp''' {
            InModuleScope -ScriptBlock {
                $result.WorkingDirectory | Should-Be 'C:\temp'
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns true' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeTrue
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method does not call New-DistributionDatabase with $DistributionDBName = distribution' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Set method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }
    }
}

Describe 'The system is in sync given Remote distribution mode' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'INSTANCENAME'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Remote'
                RemoteDistributor = 'REMOTESERVER'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Present'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME\INSTANCENAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher = $true
                DistributionDatabase = 'distribution'
                DistributionServer = 'REMOTESERVER'
                WorkingDirectory = 'C:\temp'
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'Get method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:result = Get-TargetResource @mockTestParameters
            }
        }

        It 'Get method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Get method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Get method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Get method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Get method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Ger method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Ger method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }

        It 'Get method returns Ensure = Present' {
            InModuleScope -ScriptBlock {
                $result.Ensure | Should-Be 'Present'
            }
        }

        It 'Get method returns InstanceName = ''INSTANCENAME''' {
            InModuleScope -ScriptBlock {
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Get method returns DistributorMode = ''Remote''' {
            InModuleScope -ScriptBlock {
                $result.DistributorMode | Should-Be $mockTestParameters.DistributorMode
            }
        }

        It 'Get method returns DistributionDBName = distribution' {
            InModuleScope -ScriptBlock {
                $result.DistributionDBName | Should-Be 'distribution'
            }
        }

        It 'Get method returns RemoteDistributor = ''REMOTESERVER''' {
            InModuleScope -ScriptBlock {
                $result.RemoteDistributor | Should-Be $mockTestParameters.RemoteDistributor
            }
        }

        It 'Get method returns WorkingDirectory = C:\temp' {
            InModuleScope -ScriptBlock {
                $result.WorkingDirectory | Should-Be 'C:\temp'
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns true' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeTrue
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Set method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }
    }
}

Describe 'The system is not in desired state given Local distribution, but should be Absent' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'MSSQLSERVER'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Local'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Absent'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $true
                IsPublisher = $true
                DistributionDatabase = 'distribution'
                DistributionServer = 'SERVERNAME'
                WorkingDirectory = 'C:\temp'
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'Get method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:result = Get-TargetResource @mockTestParameters
            }
        }
        It 'Get method calls Get-SqlInstanceMajorVersion with InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Get method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Get method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Ger method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Ger method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }

        It 'Get method returns Ensure = Present' {
            InModuleScope -ScriptBlock {
                $result.Ensure | Should-Be 'Present'
            }
        }

        It 'Get method returns InstanceName = ''MSSQLSERVER''' {
            InModuleScope -ScriptBlock {
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Get method returns DistributorMode = ''Local''' {
            InModuleScope -ScriptBlock {
                $result.DistributorMode | Should-Be $mockTestParameters.DistributorMode
            }
        }

        It 'Get method returns DistributionDBName = distribution' {
            InModuleScope -ScriptBlock {
                $result.DistributionDBName | Should-Be 'distribution'
            }
        }

        It 'Get method returns RemoteDistributor is empty' {
            InModuleScope -ScriptBlock {
                $result.RemoteDistributor | Should-Be 'SERVERNAME'
            }
        }

        It 'Get method returns WorkingDirectory = C:\temp' {
            InModuleScope -ScriptBlock {
                $result.WorkingDirectory | Should-Be 'C:\temp'
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns false' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeFalse
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls Uninstall-Distributor with $ReplicationServer.DistributionServer = SERVERNAME' {
            Should-Invoke -CommandName Uninstall-Distributor -ParameterFilter { $ReplicationServer.DistributionServer -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }
    }
}

Describe 'The system is not in desired state given Remote distribution, but should be Absent' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'INSTANCENAME'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Remote'
                RemoteDistributor = 'REMOTESERVER'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Absent'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME\INSTANCENAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher = $true
                DistributionDatabase = 'distribution'
                DistributionServer = 'REMOTESERVER'
                WorkingDirectory = 'C:\temp'
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'Get method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:result = Get-TargetResource @mockTestParameters
            }
        }

        It 'Get method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Get method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Get method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Get method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Get method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Ger method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Ger method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }

        It 'Get method returns Ensure = Present' {
            InModuleScope -ScriptBlock {
                $result.Ensure | Should-Be 'Present'
            }
        }

        It 'Get method returns InstanceName = ''INSTANCENAME''' {
            InModuleScope -ScriptBlock {
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Get method returns DistributorMode = ''Remote''' {
            InModuleScope -ScriptBlock {
                $result.DistributorMode | Should-Be $mockTestParameters.DistributorMode
            }
        }

        It 'Get method returns DistributionDBName = distribution' {
            InModuleScope -ScriptBlock {
                $result.DistributionDBName | Should-Be 'distribution'
            }
        }

        It 'Get method returns RemoteDistributor = ''REMOTESERVER''' {
            InModuleScope -ScriptBlock {
                $result.RemoteDistributor | Should-Be $mockTestParameters.RemoteDistributor
            }
        }

        It 'Get method returns WorkingDirectory = C:\temp' {
            InModuleScope -ScriptBlock {
                $result.WorkingDirectory | Should-Be 'C:\temp'
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns false' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeFalse
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = INSTANCENAME' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME\INSTANCENAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME' } -Times 1
        }

        It 'Set method calls Uninstall-Distributor with $ReplicationServer.DistributionServer = REMOTESERVER' {
            Should-Invoke -CommandName Uninstall-Distributor -ParameterFilter { $ReplicationServer.DistributionServer -eq 'REMOTESERVER' } -Times 1
        }

        It 'Set method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }
    }
}

Describe 'The system is in sync when Absent' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $mockPassword = ConvertTo-SecureString 'P@$$w0rd1' -AsPlainText -Force
            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @('AdminLink', $mockPassword)

            $script:mockTestParameters = @{
                InstanceName = 'MSSQLSERVER'
                AdminLinkCredentials = $mockCredentials
                DistributorMode = 'Local'
                WorkingDirectory = 'C:\temp'
                Ensure = 'Absent'
            }
        }

        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { return '99' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { return 'SERVERNAME' }
        Mock -CommandName New-ServerConnection -MockWith {
            return [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }
        Mock -CommandName New-ReplicationServer -MockWith {
            return [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher = $false
                DistributionDatabase = ''
                DistributionServer = ''
                WorkingDirectory = ''
            }
        }
        Mock -CommandName New-DistributionDatabase -MockWith { return [PSCustomObject] @{} }
        Mock -CommandName Install-LocalDistributor
        Mock -CommandName Install-RemoteDistributor
        Mock -CommandName Register-DistributorPublisher
        Mock -CommandName Uninstall-Distributor
        Mock -CommandName Wait-SqlReplicationAgent
        Mock -CommandName Import-SqlDscPreferredModule
    }

    Context 'Get method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:result = Get-TargetResource @mockTestParameters
            }
        }

        It 'Get method calls Get-SqlInstanceMajorVersion with InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Get method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Get method does not call New-DistributionDatabase' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Get method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Get method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Ger method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Ger method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }

        It 'Get method returns Ensure = Absent' {
            InModuleScope -ScriptBlock {
                $result.Ensure | Should-Be 'Absent'
            }
        }

        It 'Get method returns InstanceName = ''MSSQLSERVER''' {
            InModuleScope -ScriptBlock {
                $result.InstanceName | Should-Be $mockTestParameters.InstanceName
            }
        }

        It 'Get method returns DistributorMode as $null' {
            InModuleScope -ScriptBlock {
                $result.DistributorMode | Should-BeFalsy
            }
        }

        It 'Get method returns DistributionDBName as $null' {
            InModuleScope -ScriptBlock {
                $result.DistributionDBName | Should-BeFalsy
            }
        }

        It 'Get method returns RemoteDistributor as $null' {
            InModuleScope -ScriptBlock {
                $result.RemoteDistributor | Should-BeFalsy
            }
        }

        It 'Get method returns WorkingDirectory as $null' {
            InModuleScope -ScriptBlock {
                $result.WorkingDirectory | Should-BeFalsy
            }
        }
    }

    Context 'Test method' {
        It 'Test method returns true' {
            InModuleScope -ScriptBlock {
                Test-TargetResource @mockTestParameters | Should-BeTrue
            }
        }
    }

    Context 'Set method' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                Set-TargetResource @mockTestParameters
            }
        }

        It 'Set method calls Get-SqlInstanceMajorVersion with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlInstanceMajorVersion -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls Get-SqlLocalServerName with $InstanceName = MSSQLSERVER' {
            Should-Invoke -CommandName Get-SqlLocalServerName -ParameterFilter { $InstanceName -eq 'MSSQLSERVER' } -Times 1
        }

        It 'Set method calls New-ServerConnection with $SqlServerName = SERVERNAME' {
            Should-Invoke -CommandName New-ServerConnection -ParameterFilter { $SqlServerName -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method calls New-ReplicationServer with $ServerConnection.ServerInstance = SERVERNAME' {
            Should-Invoke -CommandName New-ReplicationServer -ParameterFilter { $ServerConnection.ServerInstance -eq 'SERVERNAME' } -Times 1
        }

        It 'Set method does not call New-DistributionDatabase with $DistributionDBName = distribution' {
            Should-Invoke -CommandName New-DistributionDatabase -Times 0
        }

        It 'Set method does not call Install-LocalDistributor' {
            Should-Invoke -CommandName Install-LocalDistributor -Times 0
        }

        It 'Set method does not call Install-RemoteDistributor' {
            Should-Invoke -CommandName Install-RemoteDistributor -Times 0
        }

        It 'Set method does not call Register-DistributorPublisher' {
            Should-Invoke -CommandName Register-DistributorPublisher -Times 0
        }

        It 'Set method does not call Uninstall-Distributor' {
            Should-Invoke -CommandName Uninstall-Distributor -Times 0
        }
    }
}

Describe 'New-ServerConnection' {
    Context 'When SQL major version is 16 (SQL Server 2022)' {
        BeforeAll {
            Mock -CommandName New-Object -ParameterFilter {
                $TypeName -eq 'Microsoft.SqlServer.Management.Common.ServerConnection'
            } -MockWith {
                return 'Mocked server connection object for {0}' -f $ArgumentList
            }
        }

        It 'Should return the server connection without throwing' {
            InModuleScope -ScriptBlock {
                $result = New-ServerConnection -SqlMajorVersion 16 -SqlServerName 'localhost\SqlInstance'

                $result | Should-Be 'Mocked server connection object for localhost\SqlInstance'
            }
        }
    }

    Context 'When SQL major version is 15 or less (SQL Server 2019 or older)' {
        BeforeAll {
            Mock -CommandName Get-ConnectionInfoAssembly -MockWith {
                return New-Object -TypeName System.Object |
                    Add-Member -Name 'GetType' -MemberType 'ScriptMethod' -Value {
                        param
                        (
                            [Parameter()]
                            $TypeName,

                            [Parameter()]
                            $ArgumentList
                        )

                        # Return type String instead of Microsoft.SqlServer.Management.Common.ServerConnection
                        return 'System.String'
                    } -PassThru -Force
            }
        }

        It 'Should return the server connection without throwing' {
            InModuleScope -ScriptBlock {
                $result = New-ServerConnection -SqlMajorVersion 15 -SqlServerName 'localhost\SqlInstance'

                <#
                    The mock of GetType() returns the type [System.String]. In the
                    New-Object call the string will be filled with the value passed
                    as ArgumentList.
                #>
                $result | Should-Be 'localhost\SqlInstance'
            }
        }
    }
}
