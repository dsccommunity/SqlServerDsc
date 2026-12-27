<#
    .SYNOPSIS
        Unit test for DSC_SqlReplication DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseDeclaredVarsMoreThanAssignments',
    '',
    Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.'
)]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlReplication'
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

Describe 'DSC_SqlReplication command metadata' {
    Context 'When checking Wait-SqlReplicationAgent metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Wait-SqlReplicationAgent').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Wait-SqlReplicationAgent'
                MockParameterName = 'TimeoutSeconds'
                MockMinimum       = 0.001
                MockMaximum       = 3600.0
            }
            @{
                MockCommandName   = 'Wait-SqlReplicationAgent'
                MockParameterName = 'PollIntervalSeconds'
                MockMinimum       = 0.001
                MockMaximum       = 60.0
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
                MockParameterName  = 'DistributorMode'
                MockExpectedValues = @('Local', 'Remote')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }

    Context 'When checking Get-SqlLocalServerName metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SqlLocalServerName').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-SqlLocalServerName').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
            }
        }
    }

    Context 'When checking New-ServerConnection metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'New-ServerConnection').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'New-ServerConnection').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
            }
        }
    }

    Context 'When checking Get-TargetResource metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
            @{
                MockCommandName    = 'Get-TargetResource'
                MockParameterName  = 'DistributorMode'
                MockExpectedValues = @('Local', 'Remote')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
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
                MockParameterName  = 'DistributorMode'
                MockExpectedValues = @('Local', 'Remote')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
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

Describe 'Wait-SqlReplicationAgent' {
    BeforeAll {
        Mock -CommandName Start-Sleep
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockAgentConnection = [PSCustomObject] @{
                ServerInstance   = 'publisher\INSTANCE'
                StatementTimeout = 42
                QueryCount       = 0
                LastQuery        = ''
                ObservedTimeout  = 0
                StartingFlags    = @(0)
                AgentXpsFlags    = @(1)
                ServiceStatus    = 4
                QueryError       = $null
                ReturnNull       = $false
                TableCount       = 1
                RowCount         = 1
            }

            $script:mockAgentConnection | Add-Member -MemberType ScriptMethod -Name ExecuteWithResults -Value {
                param
                (
                    $Query
                )

                $this.LastQuery = $Query
                $this.ObservedTimeout = $this.StatementTimeout
                $index = [System.Math]::Min($this.QueryCount, $this.StartingFlags.Count - 1)
                $xpsIndex = [System.Math]::Min($this.QueryCount, $this.AgentXpsFlags.Count - 1)
                $this.QueryCount++

                if ($this.QueryError)
                {
                    throw $this.QueryError
                }

                if ($this.ReturnNull)
                {
                    return $null
                }

                $result = [System.Data.DataSet]::new()

                for ($tableIndex = 0; $tableIndex -lt $this.TableCount; $tableIndex++)
                {
                    $table = $result.Tables.Add("Agent$tableIndex")
                    $null = $table.Columns.Add('ServiceStatus', [int])
                    $null = $table.Columns.Add('AgentXpsEnabled', [int])
                    $null = $table.Columns.Add('IsStarting', [int])

                    for ($rowIndex = 0; $rowIndex -lt $this.RowCount; $rowIndex++)
                    {
                        $null = $table.Rows.Add(
                            $this.ServiceStatus,
                            $this.AgentXpsFlags[$xpsIndex],
                            $this.StartingFlags[$index]
                        )
                    }
                }

                return $result
            }
        }
    }

    Context 'When SQL Agent is ready on the first query' {
        It 'Should return immediately using the existing publisher connection for a ready Agent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                @(Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection).Count | Should-Be 0
                $script:mockAgentConnection.QueryCount | Should-Be 1
                ($script:mockAgentConnection.LastQuery -match 'master\.dbo\.xp_sqlagent_is_starting') | Should-BeTrue
                ($script:mockAgentConnection.LastQuery -match 'master\.sys\.dm_server_services') | Should-BeTrue
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the instance directory name contains SQLAgent' {
        It 'Should select only the Agent executable even if the instance directory contains sqlagent' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection

                $predicate = [regex]::Match(
                    $script:mockAgentConnection.LastQuery,
                    '(?i)WHERE\s+LOWER\(\[filename\]\)\s+LIKE\s+N''([^'']*)'''
                )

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
    }

    Context 'When the service is running but SQL Agent is still starting' {
        It 'Should wait for startup to finish after the Agent service reports Running' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.StartingFlags = @(1, 0)

                Set-StrictMode -Version 1.0
                Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection

                $script:mockAgentConnection.QueryCount | Should-Be 2
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When Agent XPs become available on the second query' {
        It 'Should wait for Agent XPs to become available before accepting readiness' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.AgentXpsFlags = @(0, 1)
                $script:mockAgentConnection.StartingFlags = @([System.DBNull]::Value, 0)

                Set-StrictMode -Version 1.0
                Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection

                $script:mockAgentConnection.QueryCount | Should-Be 2
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When Agent XPs stay disabled' {
        It 'Should time out with XP availability details for persistently disabled XPs' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.AgentXpsFlags = @(0)
                $script:mockAgentConnection.StartingFlags = @([System.DBNull]::Value)

                $expectedObservation = $script:localizedData.Agent_Inspection_Pending -f @(
                    $script:mockAgentConnection.ServiceStatus
                    $script:mockAgentConnection.AgentXpsFlags[0]
                )

                Set-StrictMode -Version 1.0

                $null = {
                    Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection `
                        -TimeoutSeconds 0.05 -PollIntervalSeconds 0.01
                } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage "*$expectedObservation*"

                $script:mockAgentConnection.StatementTimeout | Should-Be 42
            }
        }
    }

    Context 'When the startup flag is missing and Agent XPs are enabled' {
        It 'Should reject a missing startup flag for a running Agent with XPs available' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.StartingFlags = @([System.DBNull]::Value)

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the Agent XPs flag is invalid' {
        It 'Should reject an unknown Agent XPs flag without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.AgentXpsFlags = @(9)

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the polling budget is two seconds' {
        It 'Should detect a ready Agent within a two-second polling budget' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection -TimeoutSeconds 2

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.ObservedTimeout | Should-Be 2
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the statement timeout exceeds the five-second query limit' {
        It 'Should restore the connection statement timeout after a successful check' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection

                ($script:mockAgentConnection.ObservedTimeout -le 5) | Should-BeTrue
                $script:mockAgentConnection.ObservedTimeout | Should-BeGreaterThan 0
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
            }
        }
    }

    Context 'When the inspection query fails' {
        It 'Should propagate inspection failures without retrying and restore the connection timeout' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.QueryError = 'agent-inspection-denied'

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$($script:mockAgentConnection.QueryError)*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query exception contains a nested SQL error' {
        It 'Should include the nested SQL error in the inspection error message' {
            InModuleScope -ScriptBlock {
                $mockSqlError = [System.InvalidOperationException]::new('SQL inspection rejected: diagnostic marker')

                $script:mockAgentConnection.QueryError = [System.InvalidOperationException]::new(
                    'An exception occurred while executing a Transact-SQL statement or batch.', $mockSqlError
                )

                $mockError = {
                    Set-StrictMode -Version 1.0
                    Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection
                } | Should-Throw

                # DSC's CIM boundary exposes the outer message, not the exception graph.
                $mockError.Exception.Message |
                    Should-MatchString ([System.Text.RegularExpressions.Regex]::Escape($mockSqlError.Message))
                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query returns no result table' {
        It 'Should reject missing query results without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.TableCount = 0

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query returns a null result' {
        It 'Should reject a null query result without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.ReturnNull = $true

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query returns multiple result tables' {
        It 'Should reject multiple result tables without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.TableCount = 2

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query returns a table with no rows' {
        It 'Should reject an empty result table without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.RowCount = 0

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the query returns a table with multiple rows' {
        It 'Should reject multiple result rows without retrying' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.RowCount = 2

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the startup flag is invalid' {
        It 'Should reject an unknown startup flag' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.StartingFlags = @(9)

                $expectedMessage = $script:localizedData.AgentStateInvalid -f $script:mockAgentConnection.ServerInstance

                Set-StrictMode -Version 1.0

                $null = { Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"

                $script:mockAgentConnection.QueryCount | Should-Be 1
                Should-NotInvoke -CommandName Start-Sleep
            }
        }
    }

    Context 'When the service is stopped and the startup flag is clear' {
        It 'Should time out for a stopped Agent with a clear startup flag' {
            InModuleScope -ScriptBlock {
                $script:mockAgentConnection.ServiceStatus = 1

                Set-StrictMode -Version 1.0

                $null = {
                    Wait-SqlReplicationAgent -ServerConnection $script:mockAgentConnection `
                        -TimeoutSeconds 0.05 -PollIntervalSeconds 0.01
                } |
                    Should-Throw -ExceptionType ([System.TimeoutException])

                $script:mockAgentConnection.QueryCount | Should-BeGreaterThan 0
                $script:mockAgentConnection.StatementTimeout | Should-Be 42
            }
        }
    }
}

Describe 'Set-TargetResource - SQL Agent readiness' {
    BeforeAll {
        Mock -CommandName Import-SqlDscPreferredModule
        Mock -CommandName Get-SqlInstanceMajorVersion -MockWith { '16' }
        Mock -CommandName Get-SqlLocalServerName -MockWith { 'PUBLISHER' }

        Mock -CommandName New-ServerConnection -MockWith {
            [PSCustomObject] @{
                ServerInstance = $SqlServerName
            }
        }

        Mock -CommandName New-ReplicationServer -MockWith {
            & (Get-Module -Name DSC_SqlReplication) { $script:mockAgentReplication }
        }

        Mock -CommandName Wait-SqlReplicationAgent -MockWith {
            & (Get-Module -Name DSC_SqlReplication) {
                param
                (
                    $Target
                )

                $script:mockAgentEvents.Add('wait:' + $Target)
            } $ServerConnection.ServerInstance
        }

        Mock -CommandName New-DistributionDatabase -MockWith {
            & (Get-Module -Name DSC_SqlReplication) { $script:mockAgentEvents.Add('database') }
            [PSCustomObject] @{}
        }

        Mock -CommandName Install-LocalDistributor -MockWith {
            & (Get-Module -Name DSC_SqlReplication) { $script:mockAgentEvents.Add('install-local') }
        }

        Mock -CommandName Register-DistributorPublisher -MockWith {
            & (Get-Module -Name DSC_SqlReplication) { $script:mockAgentEvents.Add('register') }
        }

        Mock -CommandName Install-RemoteDistributor -MockWith {
            & (Get-Module -Name DSC_SqlReplication) { $script:mockAgentEvents.Add('install-remote') }
        }

        Mock -CommandName Uninstall-Distributor
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockAgentEvents = [System.Collections.Generic.List[string]]::new()

            $script:mockAgentReplication = [PSCustomObject] @{
                IsDistributor = $false
                IsPublisher   = $false
            }

            $script:mockAgentSetParameters = @{
                InstanceName         = 'MSSQLSERVER'
                DistributorMode      = 'Local'
                WorkingDirectory     = 'C:\Temp'
                AdminLinkCredentials = [PSCredential]::new('AdminLink', [securestring]::new())
            }
        }
    }

    Context 'When configuring a local distributor' {
        It 'Should wait for the local Agent before creating the database and installing distribution' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Set-TargetResource @script:mockAgentSetParameters

                ($script:mockAgentEvents -join ',') | Should-Be 'wait:PUBLISHER,database,install-local,register'
            }

            Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It
        }
    }

    Context 'When configuring a remote distributor' {
        It 'Should check both Agents before registering the publisher or installing distribution' {
            InModuleScope -ScriptBlock {
                $script:mockAgentSetParameters.DistributorMode = 'Remote'
                $script:mockAgentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'

                Set-StrictMode -Version 1.0
                Set-TargetResource @script:mockAgentSetParameters

                ($script:mockAgentEvents -join ',') |
                    Should-Be 'wait:PUBLISHER,wait:DISTRIBUTOR\NAMED,register,install-remote'
            }

            Should-Invoke -CommandName New-ServerConnection -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                $SqlServerName -eq 'PUBLISHER'
            }

            Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                $SqlServerName -eq 'DISTRIBUTOR\NAMED'
            }

            Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the local SQL Agent readiness check times out' {
        BeforeAll {
            Mock -CommandName Wait-SqlReplicationAgent -MockWith {
                throw [System.TimeoutException]::new('Agent startup timed out')
            }
        }

        It 'Should leave distribution unchanged after a local readiness timeout' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = { Set-TargetResource @script:mockAgentSetParameters } |
                    Should-Throw -ExceptionType ([System.TimeoutException])

                $script:mockAgentEvents.Count | Should-Be 0
            }

            Should-NotInvoke -CommandName New-DistributionDatabase
            Should-NotInvoke -CommandName Install-LocalDistributor
            Should-NotInvoke -CommandName Register-DistributorPublisher
        }
    }

    Context 'When the remote SQL Agent denies access' {
        BeforeAll {
            Mock -CommandName Wait-SqlReplicationAgent -MockWith {
                throw [System.UnauthorizedAccessException]::new('Agent inspection denied')
            } -ParameterFilter {
                $ServerConnection.ServerInstance -eq 'DISTRIBUTOR\NAMED'
            }
        }

        It 'Should leave both servers unchanged if the remote Agent denies access' {
            InModuleScope -ScriptBlock {
                $script:mockAgentSetParameters.DistributorMode = 'Remote'
                $script:mockAgentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'

                Set-StrictMode -Version 1.0

                $null = { Set-TargetResource @script:mockAgentSetParameters } |
                    Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

                ($script:mockAgentEvents -join ',') | Should-Be 'wait:PUBLISHER'
            }

            Should-NotInvoke -CommandName Register-DistributorPublisher
            Should-NotInvoke -CommandName Install-RemoteDistributor
        }
    }

    Context 'When the local distributor is already configured' {
        It 'Should skip the Agent check for a configured local distributor' {
            InModuleScope -ScriptBlock {
                $script:mockAgentReplication.IsDistributor = $true

                Set-StrictMode -Version 1.0
                Set-TargetResource @script:mockAgentSetParameters

                $script:mockAgentEvents.Count | Should-Be 0
            }

            Should-NotInvoke -CommandName Wait-SqlReplicationAgent
        }
    }

    Context 'When the remote publisher is already configured' {
        It 'Should skip the Agent check for a configured remote publisher' {
            InModuleScope -ScriptBlock {
                $script:mockAgentSetParameters.DistributorMode = 'Remote'
                $script:mockAgentSetParameters.RemoteDistributor = 'DISTRIBUTOR\NAMED'
                $script:mockAgentReplication.IsPublisher = $true

                Set-StrictMode -Version 1.0
                Set-TargetResource @script:mockAgentSetParameters
            }

            Should-NotInvoke -CommandName Wait-SqlReplicationAgent
            Should-NotInvoke -CommandName Register-DistributorPublisher
        }
    }

    Context 'When removing replication' {
        It 'Should remove replication without waiting for the Agent' {
            InModuleScope -ScriptBlock {
                $script:mockAgentSetParameters.Ensure = 'Absent'
                $script:mockAgentReplication.IsDistributor = $true

                Set-StrictMode -Version 1.0
                Set-TargetResource @script:mockAgentSetParameters
            }

            Should-NotInvoke -CommandName Wait-SqlReplicationAgent
            Should-Invoke -CommandName Uninstall-Distributor -Exactly -Times 1 -Scope It
        }
    }
}

Describe 'Get-SqlLocalServerName' {
    Context 'When resolving the default SQL Server instance' {
        It 'Should return the computer name for the default instance' {
            InModuleScope -ScriptBlock {
                <#
                    Use the DscResource.Common helper to get the computer name
                    on all supported platforms.
                #>
                $mockComputerName = Get-ComputerName

                Set-StrictMode -Version 1.0
                Get-SqlLocalServerName -InstanceName MSSQLSERVER | Should-Be $mockComputerName
            }
        }
    }

    Context 'When resolving a named SQL Server instance' {
        It 'Should return the computer name and instance name for a named instance' {
            InModuleScope -ScriptBlock {
                <#
                    Use the DscResource.Common helper to get the computer name
                    on all supported platforms.
                #>
                $mockComputerName = Get-ComputerName

                Set-StrictMode -Version 1.0
                Get-SqlLocalServerName -InstanceName InstanceName | Should-Be "$($mockComputerName)\InstanceName"
            }
        }
    }
}

Describe 'DSC_SqlReplication' {
    Context 'When local distribution is absent and should be present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'MSSQLSERVER'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Local'
                    WorkingDirectory     = 'C:\Temp'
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
                    IsDistributor        = $false
                    IsPublisher          = $false
                    DistributionDatabase = ''
                    DistributionServer   = 'SERVERNAME'
                    WorkingDirectory     = ''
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Absent for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Should return ''MSSQLSERVER'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return $null for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributorMode') | Should-BeTrue
                    $result.DistributorMode | Should-BeNull
                }
            }

            It 'Should return $null for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributionDBName') | Should-BeTrue
                    $result.DistributionDBName | Should-BeNull
                }
            }

            It 'Should return $null for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('RemoteDistributor') | Should-BeTrue
                    $result.RemoteDistributor | Should-BeNull
                }
            }

            It 'Should return $null for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('WorkingDirectory') | Should-BeTrue
                    $result.WorkingDirectory | Should-BeNull
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeFalse
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should call New-DistributionDatabase with DistributionDBName distribution' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-DistributionDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                    $DistributionDBName -eq 'distribution'
                }
            }

            It 'Should call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Install-LocalDistributor -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ReplicationServer.DistributionServer -eq 'SERVERNAME'
                }
            }

            It 'Should call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It -ParameterFilter {
                    $PublisherName -eq 'SERVERNAME'
                }
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }
        }
    }

    Context 'When remote distribution is absent and should be present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'INSTANCENAME'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Remote'
                    RemoteDistributor    = 'REMOTESERVER'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Present'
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
                    IsDistributor        = $false
                    IsPublisher          = $false
                    DistributionDatabase = ''
                    DistributionServer   = ''
                    WorkingDirectory     = ''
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Absent for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Should return ''INSTANCENAME'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return $null for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributorMode') | Should-BeTrue
                    $result.DistributorMode | Should-BeNull
                }
            }

            It 'Should return $null for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributionDBName') | Should-BeTrue
                    $result.DistributionDBName | Should-BeNull
                }
            }

            It 'Should return $null for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('RemoteDistributor') | Should-BeTrue
                    $result.RemoteDistributor | Should-BeNull
                }
            }

            It 'Should return $null for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('WorkingDirectory') | Should-BeTrue
                    $result.WorkingDirectory | Should-BeNull
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeFalse
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should open one connection to the publisher and one to the remote distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 2 -Scope It
                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'REMOTESERVER'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call Register-DistributorPublisher with the remote connection' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Register-DistributorPublisher -Exactly -Times 1 -Scope It -ParameterFilter {
                    $PublisherName -eq 'SERVERNAME\INSTANCENAME' `
                    -and $ServerConnection.ServerInstance -eq 'REMOTESERVER'
                }
            }

            It 'Should call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Install-RemoteDistributor -Exactly -Times 1 -Scope It -ParameterFilter {
                    $RemoteDistributor -eq 'REMOTESERVER'
                }
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }
        }

        Context 'When Set-TargetResource receives remote mode without RemoteDistributor' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockTestParameters.Remove('RemoteDistributor')
                }
            }

            It 'Should report the missing remote distributor' {
                InModuleScope -ScriptBlock {
                    $mockErrorMessage = [System.ArgumentException]::new($script:localizedData.NoRemoteDistributor, 'RemoteDistributor').Message

                    Set-StrictMode -Version 1.0

                    $null = { Set-TargetResource @script:mockTestParameters } |
                        Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }
    }

    Context 'When local distribution is already present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'MSSQLSERVER'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Local'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Present'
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
                    IsDistributor        = $true
                    IsPublisher          = $true
                    DistributionDatabase = 'distribution'
                    DistributionServer   = 'SERVERNAME'
                    WorkingDirectory     = 'C:\temp'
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Present for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return ''MSSQLSERVER'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return ''Local'' for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributorMode | Should-Be $script:mockTestParameters.DistributorMode
                }
            }

            It 'Should return ''distribution'' for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributionDBName | Should-Be 'distribution'
                }
            }

            It 'Should return ''SERVERNAME'' for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.RemoteDistributor | Should-Be 'SERVERNAME'
                }
            }

            It 'Should return ''C:\temp'' for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.WorkingDirectory | Should-Be 'C:\temp'
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeTrue
                }
            }

            Context 'When the requested distributor mode is Remote' {
                It 'Should return false for a remote request with a local distributor' {
                    InModuleScope -ScriptBlock {
                        $remoteParameters = $script:mockTestParameters.Clone()
                        $remoteParameters.DistributorMode = 'Remote'
                        $remoteParameters.RemoteDistributor = 'REMOTESERVER'

                        Set-StrictMode -Version 1.0
                        Test-TargetResource @remoteParameters | Should-BeFalse
                    }
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }
        }
    }

    Context 'When remote distribution is already present' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'INSTANCENAME'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Remote'
                    RemoteDistributor    = 'REMOTESERVER'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Present'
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
                    IsDistributor        = $false
                    IsPublisher          = $true
                    DistributionDatabase = 'distribution'
                    DistributionServer   = 'REMOTESERVER'
                    WorkingDirectory     = 'C:\temp'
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Present for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return ''INSTANCENAME'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return ''Remote'' for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributorMode | Should-Be $script:mockTestParameters.DistributorMode
                }
            }

            It 'Should return distribution for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributionDBName | Should-Be 'distribution'
                }
            }

            It 'Should return ''REMOTESERVER'' for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.RemoteDistributor | Should-Be $script:mockTestParameters.RemoteDistributor
                }
            }

            It 'Should return C:\temp for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.WorkingDirectory | Should-Be 'C:\temp'
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeTrue
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }
        }
    }

    Context 'When local distribution is present and should be absent' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'MSSQLSERVER'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Local'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Absent'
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
                    IsDistributor        = $true
                    IsPublisher          = $true
                    DistributionDatabase = 'distribution'
                    DistributionServer   = 'SERVERNAME'
                    WorkingDirectory     = 'C:\temp'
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Present for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return ''MSSQLSERVER'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return ''Local'' for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributorMode | Should-Be $script:mockTestParameters.DistributorMode
                }
            }

            It 'Should return distribution for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributionDBName | Should-Be 'distribution'
                }
            }

            It 'Should return SERVERNAME as the remote distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.RemoteDistributor | Should-Be 'SERVERNAME'
                }
            }

            It 'Should return C:\temp for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.WorkingDirectory | Should-Be 'C:\temp'
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeFalse
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should call Uninstall-Distributor with DistributionServer SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Uninstall-Distributor -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Uninstall-Distributor -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ReplicationServer.DistributionServer -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }
        }
    }

    Context 'When remote distribution is present and should be absent' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'INSTANCENAME'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Remote'
                    RemoteDistributor    = 'REMOTESERVER'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Absent'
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
                    IsDistributor        = $false
                    IsPublisher          = $true
                    DistributionDatabase = 'distribution'
                    DistributionServer   = 'REMOTESERVER'
                    WorkingDirectory     = 'C:\temp'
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Present for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Present'
                }
            }

            It 'Should return ''INSTANCENAME'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return ''Remote'' for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributorMode | Should-Be $script:mockTestParameters.DistributorMode
                }
            }

            It 'Should return distribution for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.DistributionDBName | Should-Be 'distribution'
                }
            }

            It 'Should return ''REMOTESERVER'' for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.RemoteDistributor | Should-Be $script:mockTestParameters.RemoteDistributor
                }
            }

            It 'Should return C:\temp for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.WorkingDirectory | Should-Be 'C:\temp'
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeFalse
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'INSTANCENAME'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME\INSTANCENAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME\INSTANCENAME'
                }
            }

            It 'Should call Uninstall-Distributor with DistributionServer REMOTESERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Uninstall-Distributor -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName Uninstall-Distributor -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ReplicationServer.DistributionServer -eq 'REMOTESERVER'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }
        }
    }

    Context 'When distribution is already absent' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $mockPassword = ConvertTo-SecureString -String 'P@$$w0rd1' -AsPlainText -Force
                $mockCredentials = [System.Management.Automation.PSCredential]::new('AdminLink', $mockPassword)

                $script:mockTestParameters = @{
                    InstanceName         = 'MSSQLSERVER'
                    AdminLinkCredentials = $mockCredentials
                    DistributorMode      = 'Local'
                    WorkingDirectory     = 'C:\temp'
                    Ensure               = 'Absent'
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
                    IsDistributor        = $false
                    IsPublisher          = $false
                    DistributionDatabase = ''
                    DistributionServer   = ''
                    WorkingDirectory     = ''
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

        Context 'When calling Get-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $null = Get-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }

            It 'Should return Absent for Ensure' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.Ensure | Should-Be 'Absent'
                }
            }

            It 'Should return ''MSSQLSERVER'' for InstanceName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.InstanceName | Should-Be $script:mockTestParameters.InstanceName
                }
            }

            It 'Should return $null for DistributorMode' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributorMode') | Should-BeTrue
                    $result.DistributorMode | Should-BeNull
                }
            }

            It 'Should return $null for DistributionDBName' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('DistributionDBName') | Should-BeTrue
                    $result.DistributionDBName | Should-BeNull
                }
            }

            It 'Should return $null for RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('RemoteDistributor') | Should-BeTrue
                    $result.RemoteDistributor | Should-BeNull
                }
            }

            It 'Should return $null for WorkingDirectory' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    $result = Get-TargetResource @script:mockTestParameters

                    $result.ContainsKey('WorkingDirectory') | Should-BeTrue
                    $result.WorkingDirectory | Should-BeNull
                }
            }
        }

        Context 'When calling Test-TargetResource' {
            It 'Should return true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Test-TargetResource @script:mockTestParameters | Should-BeTrue
                }
            }
        }

        Context 'When calling Set-TargetResource' {
            It 'Should call Get-SqlInstanceMajorVersion with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlInstanceMajorVersion -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call Get-SqlLocalServerName with InstanceName MSSQLSERVER' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName Get-SqlLocalServerName -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'MSSQLSERVER'
                }
            }

            It 'Should call New-ServerConnection with SqlServerName SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ServerConnection -Exactly -Times 1 -Scope It -ParameterFilter {
                    $SqlServerName -eq 'SERVERNAME'
                }
            }

            It 'Should call New-ReplicationServer with ServerInstance SERVERNAME' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-Invoke -CommandName New-ReplicationServer -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerConnection.ServerInstance -eq 'SERVERNAME'
                }
            }

            It 'Should not call New-DistributionDatabase' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName New-DistributionDatabase
            }

            It 'Should not call Install-LocalDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-LocalDistributor
            }

            It 'Should not call Install-RemoteDistributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Install-RemoteDistributor
            }

            It 'Should not call Register-DistributorPublisher' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Register-DistributorPublisher
            }

            It 'Should not call Uninstall-Distributor' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Set-TargetResource @script:mockTestParameters
                }

                Should-NotInvoke -CommandName Uninstall-Distributor
            }
        }
    }
}

Describe 'New-ServerConnection' {
    Context 'When connecting to SQL Server 2022 with the SqlServer module' {
        BeforeAll {
            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return [pscustomobject] @{ Name = 'SqlServer' }
            }

            Mock -CommandName Get-ConnectionInfoAssembly
        }

        It 'Should return the server connection without throwing' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = New-ServerConnection -SqlMajorVersion 16 -SqlServerName 'localhost\SqlInstance'

                Should-HaveType -Actual $mockResult -Expected ([Microsoft.SqlServer.Management.Common.ServerConnection])
                $mockResult.ServerInstance | Should-Be 'localhost\SqlInstance'
            }

            Should-NotInvoke -CommandName Get-ConnectionInfoAssembly
        }
    }

    BeforeDiscovery {
        $mockSqlpsTestCases = @(
            @{ MockSqlMajorVersion = '16' }
            @{ MockSqlMajorVersion = '17' }
        )
    }

    Context 'When the replication assembly is unavailable with the SQLPS module' {
        BeforeAll {
            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return [pscustomobject] @{ Name = 'SQLPS' }
            }

            Mock -CommandName Get-RmoAssembly -MockWith {
                throw [System.IO.FileNotFoundException]::new('The replication assembly is unavailable.')
            }
        }

        It 'Should report a connection error for SQL major version <MockSqlMajorVersion>' -ForEach $mockSqlpsTestCases {
            InModuleScope -Parameters @{ MockSqlMajorVersion = $MockSqlMajorVersion } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.FailedInFunction -f 'New-ServerConnection'

                $null = {
                    Set-StrictMode -Version 1.0
                    New-ServerConnection -SqlMajorVersion $MockSqlMajorVersion -SqlServerName 'localhost\SqlInstance'
                } | Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockExpectedMessage*"
            }

            Should-Invoke -CommandName Get-RmoAssembly -Exactly -Times 1 -Scope It -ParameterFilter {
                $SqlMajorVersion -eq $MockSqlMajorVersion
            }
        }
    }

    Context 'When SQL major version is 15 or less (SQL Server 2019 or older)' {
        BeforeAll {
            Mock -CommandName Get-ConnectionInfoAssembly -MockWith {
                return [System.Object]::new() |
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
                Set-StrictMode -Version 1.0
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
