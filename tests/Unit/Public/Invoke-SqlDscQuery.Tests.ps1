[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'Because ConvertTo-SecureString is used to simplify the tests.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Invoke-SqlDscQuery' -Tag 'Public' {
    BeforeDiscovery {
        $mockConnectionFailureCases = foreach ($mockErrorKind in @('non-terminating', 'statement-terminating'))
        {
            @{
                MockErrorKind = $mockErrorKind
                MockPassThru  = $false
            }
            @{
                MockErrorKind = $mockErrorKind
                MockPassThru  = $true
            }
        }
    }

    Context 'When connection setup reports a <MockErrorKind> error with PassThru <MockPassThru>' -ForEach $mockConnectionFailureCases {
        BeforeAll {
            $mockQueryParameters = @{
                ServerName   = 'TestServer'
                DatabaseName = 'Sales'
                Query        = 'SELECT 1'
                RedactText   = '1'
                Force        = $true
                PassThru     = $MockPassThru
            }

            $mockConnectionError = [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new(
                    'Connection failed',
                    [System.TimeoutException]::new('Connection timed out')
                ),
                'CS0002',
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                $mockQueryParameters.ServerName
            )

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                if ($MockErrorKind -eq 'statement-terminating')
                {
                    $PSCmdlet.ThrowTerminatingError($mockConnectionError)
                }

                # Pester runs the mock body with its own preferences.
                $mockErrorParameters = @{ ErrorRecord = $mockConnectionError }

                if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                {
                    $mockErrorParameters.ErrorAction = $PesterBoundParameters.ErrorAction
                }

                Write-Error @mockErrorParameters
            }

            Mock -CommandName ConvertTo-RedactedText
        }

        It 'Should let a typed catch handle the connection error with ErrorAction Stop' {
            $records = @(
                try
                {
                    Invoke-SqlDscQuery @mockQueryParameters -ErrorAction 'Stop'
                }
                catch [System.InvalidOperationException]
                {
                    $_
                }
            )

            $records.Count | Should-Be 1
            $records[0].Exception | Should-HaveType ([System.InvalidOperationException])
            $records[0].Exception.Message | Should-Be 'Connection failed'
            $records[0].Exception.InnerException | Should-HaveType ([System.TimeoutException])
            ($records[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'CS0002'

            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName ConvertTo-RedactedText
        }
    }

    Context 'When redacting the query fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName ConvertTo-RedactedText -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Invoke-SqlDscQuery -ServerObject $mockServer -Query 'SELECT 1' -RedactText '1' -DatabaseName 'Sales' -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Invoke-SqlDscQuery').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Invoke-SqlDscQuery'
            MockParameterSetName   = 'ByServerName'
            # cSpell: disable-next
            MockExpectedParameters = '-DatabaseName <string> -Query <string> [-ServerName <string>] [-InstanceName <string>] [-Credential <pscredential>] [-LoginType <string>] [-Encrypt] [-PassThru] [-StatementTimeout <int>] [-RedactText <string[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Invoke-SqlDscQuery'
            MockParameterSetName   = 'ByServerObject'
            # cSpell: disable-next
            MockExpectedParameters = '-ServerObject <Server> -DatabaseName <string> -Query <string> [-PassThru] [-StatementTimeout <int>] [-RedactText <string[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should use ByServerName as the default parameter set' {
        (Get-Command -Name 'Invoke-SqlDscQuery').DefaultParameterSet | Should-Be 'ByServerName'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'Invoke-SqlDscQuery'
            MockParameterSetName           = 'ByServerName'
            MockExpectedPipelineParameters = @()
        }
        @{
            MockCommandName                = 'Invoke-SqlDscQuery'
            MockParameterSetName           = 'ByServerObject'
            MockExpectedPipelineParameters = @('ServerObject')
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockPipelineParameters = @(
            $mockParameterSet.Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Invoke-SqlDscQuery').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Invoke-SqlDscQuery'
            MockParameterName  = 'LoginType'
            MockExpectedValues = @('Integrated', 'WindowsUser', 'SqlLogin')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Invoke-SqlDscQuery').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Data.DataSet') -IgnoreOrder
    }

    Context 'When executing a query that cannot return any results' {
        BeforeAll {
            $databaseObject = New-Object -TypeName PSCustomObject |
                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MockDatabase' -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'ExecuteNonQuery' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $sqlCommand
                    )

                    $script:mockMethodExecuteNonQueryCallCount += 1
                } -PassThru -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'NoteProperty' -Name 'Databases' -Value @{
                    'MockDatabase' = $databaseObject
                } -PassThru -Force

            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' |
                Add-Member -MemberType 'NoteProperty' -Name 'StatementTimeout' -Value 100 -PassThru -Force

            $mockServerObject.ConnectionContext = $mockConnectionContext
            $mockServerObject.InstanceName = 'MockInstance'
        }

        BeforeEach {
            $script:mockMethodExecuteNonQueryCallCount = 0
            $script:mockMethodExecuteWithResultsCallCount = 0
        }

        Context 'When calling using an existing server object' {
            Context 'When calling the command with only mandatory parameters' {
                Context 'When using parameter Confirm with value $false' {
                    It 'Should execute the query without throwing and without returning any result' {
                        $result = Invoke-SqlDscQuery -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Confirm:$false

                        $result | Should-BeFalsy

                        $mockMethodExecuteNonQueryCallCount | Should-Be 1
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should execute the query without throwing and without returning any result' {
                        $result = Invoke-SqlDscQuery -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                        $result | Should-BeFalsy

                        $mockMethodExecuteNonQueryCallCount | Should-Be 1
                    }
                }

                Context 'When using parameter WhatId' {
                    It 'Should execute the query without throwing and without returning any result' {
                        $result = Invoke-SqlDscQuery -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -WhatIf

                        $result | Should-BeFalsy

                        $mockMethodExecuteNonQueryCallCount | Should-Be 0
                    }
                }

                Context 'When passing parameter ServerObject over the pipeline' {
                    It 'Should execute the query without throwing and without returning any result' {
                        $result = $mockServerObject | Invoke-SqlDscQuery -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                        $result | Should-BeFalsy

                        $mockMethodExecuteNonQueryCallCount | Should-Be 1
                    }
                }
            }

            Context 'When calling the command with optional parameter StatementTimeout' {
                It 'Should execute the query without throwing and without returning any result' {
                    $result = Invoke-SqlDscQuery -StatementTimeout 900 -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                    $result | Should-BeFalsy

                    $mockMethodExecuteNonQueryCallCount | Should-Be 1
                }
            }

            Context 'When calling the command with optional parameter RedactText' {
                It 'Should execute the query without throwing and without returning any result' {
                    $result = Invoke-SqlDscQuery -RedactText @('MyString') -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                    $result | Should-BeFalsy

                    $mockMethodExecuteNonQueryCallCount | Should-Be 1
                }
            }
        }

        Context 'When calling by using server name and instance name' {
            BeforeAll {
                $mockSqlCredentialUserName = 'TestUserName12345'
                $mockSqlCredentialPassword = 'StrongOne7.'
                $mockSqlCredentialSecurePassword = ConvertTo-SecureString -String $mockSqlCredentialPassword -AsPlainText -Force
                $mockSqlCredential = [System.Management.Automation.PSCredential]::new($mockSqlCredentialUserName, $mockSqlCredentialSecurePassword)

                Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                    return $mockServerObject
                }
            }

            It 'Should execute the query without throwing and without returning any result' {
                $result = Invoke-SqlDscQuery -ServerName 'localhost' -InstanceName 'INSTANCE' -LoginType 'WindowsUser' -Credential $mockSqlCredential -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                $result | Should-BeFalsy

                $mockMethodExecuteNonQueryCallCount | Should-Be 1

                Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Scope It -Times 1
            }

            Context 'When calling the command with optional parameter Encrypt' {
                It 'Should execute the query without throwing and without returning any result' {
                    $result = Invoke-SqlDscQuery -Encrypt -ServerName 'localhost' -InstanceName 'INSTANCE' -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                    $result | Should-BeFalsy

                    $mockMethodExecuteNonQueryCallCount | Should-Be 1

                    Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When executing a query that should return results' {
        BeforeAll {
            $databaseObject = New-Object -TypeName PSCustomObject |
                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MockDatabase' -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'ExecuteWithResults' -Value {
                    param
                    (
                        [Parameter()]
                        [System.String]
                        $sqlCommand
                    )

                    $script:mockMethodExecuteWithResultsCallCount += 1

                    return New-Object -TypeName 'System.Data.DataSet'
                } -PassThru -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'NoteProperty' -Name 'Databases' -Value @{
                    'MockDatabase' = $databaseObject
                } -PassThru -Force

            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' |
                Add-Member -MemberType 'NoteProperty' -Name 'StatementTimeout' -Value 100 -PassThru -Force

            $mockServerObject.ConnectionContext = $mockConnectionContext
        }

        BeforeEach {
            $script:mockMethodExecuteWithResultsCallCount = 0
        }

        Context 'When calling using an existing server object' {
            Context 'When calling the command with optional parameter PassThru' {
                Context 'When using parameter Confirm with value $false' {
                    It 'Should execute the query without throwing and return the expected data set' {
                        $result = Invoke-SqlDscQuery -PassThru -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Confirm:$false

                        $result | Should-HaveType ([System.Data.DataSet])

                        $mockMethodExecuteWithResultsCallCount | Should-Be 1
                    }
                }

                Context 'When using parameter Force' {
                    It 'Should execute the query without throwing and return the expected data set' {
                        $result = Invoke-SqlDscQuery -PassThru -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                        $result | Should-HaveType ([System.Data.DataSet])

                        $mockMethodExecuteWithResultsCallCount | Should-Be 1
                    }
                }

                Context 'When using parameter WhatIf' {
                    It 'Should execute the query without throwing and return the expected data set' {
                        $result = Invoke-SqlDscQuery -PassThru -ServerObject $mockServerObject -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -WhatIf

                        $result | Should-BeFalsy

                        $mockMethodExecuteWithResultsCallCount | Should-Be 0
                    }
                }

                Context 'When passing parameter ServerObject over the pipeline' {
                    It 'Should execute the query without throwing and return the expected data set' {
                        $result = $mockServerObject | Invoke-SqlDscQuery -PassThru -DatabaseName 'MockDatabase' -Query 'select name from sys.databases' -Force

                        $result | Should-HaveType ([System.Data.DataSet])

                        $mockMethodExecuteWithResultsCallCount | Should-Be 1
                    }
                }
            }
        }
    }

    BeforeDiscovery {
        $mockQueryMethodCases = @(
            @{
                MockQueryMethod          = 'ExecuteNonQuery'
                MockPassThru             = $false
                MockNonQueryCallCount    = 1
                MockWithResultsCallCount = 0
            }
            @{
                MockQueryMethod          = 'ExecuteWithResults'
                MockPassThru             = $true
                MockNonQueryCallCount    = 0
                MockWithResultsCallCount = 1
            }
        )

        $mockTimeoutCases = @(
            @{
                MockInitialTimeout = 0
                MockNextTimeout    = 15
            }
            @{
                MockInitialTimeout = 15
                MockNextTimeout    = 0
            }
        )
    }

    Context 'When executing a query with <MockQueryMethod> on a supplied server' -ForEach $mockQueryMethodCases {
        BeforeAll {
            $mockSensitiveText = 'TimeoutProbeSecret'
            $mockFailureCause = [System.TimeoutException]::new('Query timed out')
            $mockFailure = [System.InvalidOperationException]::new('Query failed', $mockFailureCause)

            $mockQueryParameters = @{
                DatabaseName = 'Sales'
                Query        = "SELECT '$mockSensitiveText'"
                RedactText   = $mockSensitiveText
                PassThru     = $MockPassThru
                Force        = $true
            }
        }

        BeforeEach {
            $mockServersByTimeout = @{}

            foreach ($initialTimeout in @(0, 15))
            {
                $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                $mockConnection.StatementTimeout = $initialTimeout
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new($mockConnection)
                $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')

                Add-Member -InputObject $mockDatabase -NotePropertyName MockQueryState -NotePropertyValue @{
                    NonQueryCalls    = 0
                    WithResultsCalls = 0
                    Timeout          = $null
                    Failure          = $null
                    DataSet          = [System.Data.DataSet]::new()
                }

                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name ExecuteNonQuery -Value {
                    $this.MockQueryState.NonQueryCalls++
                    $this.MockQueryState.Timeout = $this.Parent.ConnectionContext.StatementTimeout

                    if ($null -ne $this.MockQueryState.Failure)
                    {
                        throw $this.MockQueryState.Failure
                    }

                    return 1
                }

                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name ExecuteWithResults -Value {
                    $this.MockQueryState.WithResultsCalls++
                    $this.MockQueryState.Timeout = $this.Parent.ConnectionContext.StatementTimeout

                    if ($null -ne $this.MockQueryState.Failure)
                    {
                        throw $this.MockQueryState.Failure
                    }

                    return $this.MockQueryState.DataSet
                }

                $mockServer.Databases.Add($mockDatabase)
                $mockServersByTimeout[$initialTimeout] = $mockServer
            }
        }

        Context 'When the statement timeout override is omitted' {
            It 'Should execute the query with the original timeout' {
                $mockServer = $mockServersByTimeout[15]
                $mockQueryState = $mockServer.Databases['Sales'].MockQueryState

                $result = @(Invoke-SqlDscQuery @mockQueryParameters -ServerObject $mockServer)

                $result.Count | Should-Be $MockWithResultsCallCount
                $mockQueryState.NonQueryCalls | Should-Be $MockNonQueryCallCount
                $mockQueryState.WithResultsCalls | Should-Be $MockWithResultsCallCount
                $mockQueryState.Timeout | Should-Be 15
                $mockServer.ConnectionContext.StatementTimeout | Should-Be 15
            }
        }

        Context 'When overriding an original statement timeout of <MockInitialTimeout> seconds' -ForEach $mockTimeoutCases {
            BeforeEach {
                $mockServer = $mockServersByTimeout[$MockInitialTimeout]
                $mockNextServer = $mockServersByTimeout[$MockNextTimeout]
                $mockQueryState = $mockServer.Databases['Sales'].MockQueryState
                $mockNextQueryState = $mockNextServer.Databases['Sales'].MockQueryState
            }

            It 'Should use the override during execution and restore the original timeout on success' {
                $result = @(Invoke-SqlDscQuery @mockQueryParameters -ServerObject $mockServer -StatementTimeout 42)

                $result.Count | Should-Be $MockWithResultsCallCount
                if ($MockPassThru)
                {
                    $result[0] | Should-BeSame $mockQueryState.DataSet
                }

                $mockQueryState.NonQueryCalls | Should-Be $MockNonQueryCallCount
                $mockQueryState.WithResultsCalls | Should-Be $MockWithResultsCallCount
                $mockQueryState.Timeout | Should-Be 42
                $mockServer.ConnectionContext.StatementTimeout | Should-Be $MockInitialTimeout
            }

            It 'Should report a query failure without query text and restore both server timeouts' {
                $mockQueryState.Failure = $mockFailure
                $mockServers = @($mockServer, $mockNextServer)

                $records = @($mockServers | Invoke-SqlDscQuery @mockQueryParameters -StatementTimeout 42 -ErrorAction 'Continue' 2>&1)
                $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

                $commandErrors.Count | Should-Be 1
                $commandErrors[0].FullyQualifiedErrorId | Should-Be 'ISDQ0001,Invoke-SqlDscQuery'
                $commandErrors[0].TargetObject | Should-Be 'Sales'
                $commandErrors[0].Exception.Message | Should-BeLikeString '*Query failed*'
                $commandErrors[0].Exception.GetBaseException() | Should-BeSame $mockFailureCause
                $commandErrors[0].ToString() | Should-NotMatchString $mockSensitiveText
                $result.Count | Should-Be $MockWithResultsCallCount
                if ($MockPassThru)
                {
                    $result[0] | Should-BeSame $mockNextQueryState.DataSet
                }

                $mockQueryState.NonQueryCalls | Should-Be $MockNonQueryCallCount
                $mockQueryState.WithResultsCalls | Should-Be $MockWithResultsCallCount
                $mockQueryState.Timeout | Should-Be 42
                $mockServer.ConnectionContext.StatementTimeout | Should-Be $MockInitialTimeout
                $mockNextQueryState.NonQueryCalls | Should-Be $MockNonQueryCallCount
                $mockNextQueryState.WithResultsCalls | Should-Be $MockWithResultsCallCount
                $mockNextQueryState.Timeout | Should-Be 42
                $mockNextServer.ConnectionContext.StatementTimeout | Should-Be $MockNextTimeout
            }

            It 'Should restore the failed server timeout before a caller catches the query failure' {
                $mockQueryState.Failure = $mockFailure
                $mockServers = @($mockServer, $mockNextServer)
                $caughtError = $null
                $result = [System.Collections.Generic.List[System.Object]]::new()

                try
                {
                    $mockServers | Invoke-SqlDscQuery @mockQueryParameters -StatementTimeout 42 -ErrorAction 'Stop' |
                        ForEach-Object -Process { $result.Add($_) }
                }
                catch [System.Management.Automation.ActionPreferenceStopException]
                {
                    $caughtError = $_
                }

                $caughtError.FullyQualifiedErrorId | Should-Be 'ISDQ0001,Invoke-SqlDscQuery'
                $caughtError.Exception.GetBaseException() | Should-BeSame $mockFailureCause
                $result.Count | Should-Be 0
                $mockQueryState.NonQueryCalls | Should-Be $MockNonQueryCallCount
                $mockQueryState.WithResultsCalls | Should-Be $MockWithResultsCallCount
                $mockQueryState.Timeout | Should-Be 42
                $mockServer.ConnectionContext.StatementTimeout | Should-Be $MockInitialTimeout
                $mockNextQueryState.NonQueryCalls | Should-Be 0
                $mockNextQueryState.WithResultsCalls | Should-Be 0
                $mockNextServer.ConnectionContext.StatementTimeout | Should-Be $MockNextTimeout
            }
        }
    }

    Context 'When an exception is thrown' {
        BeforeAll {
            $databaseObject = New-Object -TypeName PSCustomObject |
                Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MockDatabase' -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'ExecuteWithResults' -Value {
                    $script:mockMethodExecuteWithResultsCallCount += 1

                    throw 'Mocked error'
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'ExecuteNonQuery' -Value {
                    $script:mockMethodExecuteNonQueryCallCount += 1
                } -PassThru -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server' |
                Add-Member -MemberType 'NoteProperty' -Name 'Databases' -Value @{
                    'MockDatabase' = $databaseObject
                } -PassThru -Force

            $mockConnectionContext = New-Object -TypeName 'Microsoft.SqlServer.Management.Common.ServerConnection' |
                Add-Member -MemberType 'NoteProperty' -Name 'StatementTimeout' -Value 100 -PassThru -Force

            $mockServerObject.ConnectionContext = $mockConnectionContext
        }

        BeforeEach {
            $script:mockMethodExecuteWithResultsCallCount = 0
            $script:mockMethodExecuteNonQueryCallCount = 0
        }

        Context 'When ErrorAction is set to Stop' {
            BeforeAll {
                $mockInvokeSqlDscQueryParameters = @{
                    PassThru     = $true
                    ServerObject = $mockServerObject
                    DatabaseName = 'MockDatabase'
                    Query        = 'select name from sys.databases'
                    Force        = $true
                    ErrorAction  = 'Stop'
                }
            }

            Context 'When executing a query that should return results' {
                It 'Should throw the correct error' {
                    $null = {
                        Invoke-SqlDscQuery @mockInvokeSqlDscQueryParameters
                    } | Should-Throw -ExceptionMessage '*Mocked error*' -FullyQualifiedErrorId 'ISDQ0001,Invoke-SqlDscQuery'

                    $mockMethodExecuteWithResultsCallCount | Should-Be 1
                }
            }

            Context 'When executing a query that cannot return any results' {
                It 'Should throw the correct error' {
                    $null = {
                        Invoke-SqlDscQuery @mockInvokeSqlDscQueryParameters
                    } | Should-Throw -ExceptionMessage '*Mocked error*'

                    $mockMethodExecuteWithResultsCallCount | Should-Be 1
                }
            }
        }

        Context 'When ErrorAction is set to Ignore or SilentlyContinue' {
            BeforeAll {
                $mockInvokeSqlDscQueryParameters = @{
                    PassThru     = $true
                    ServerObject = $mockServerObject
                    DatabaseName = 'MockDatabase'
                    Query        = 'select name from sys.databases'
                    Force        = $true
                    ErrorAction  = 'Ignore'
                }
            }

            Context 'When executing a query that should return results' {
                It 'Should not throw an exception and does not return any result' {
                    $result = Invoke-SqlDscQuery @mockInvokeSqlDscQueryParameters

                    $result | Should-BeFalsy

                    $mockMethodExecuteWithResultsCallCount | Should-Be 1
                }
            }

            Context 'When executing a query that cannot return any results' {
                It 'Should not throw an exception and does not return any result' {
                    $result = Invoke-SqlDscQuery @mockInvokeSqlDscQueryParameters

                    $result | Should-BeFalsy

                    $mockMethodExecuteWithResultsCallCount | Should-Be 1
                }
            }
        }
    }
}
