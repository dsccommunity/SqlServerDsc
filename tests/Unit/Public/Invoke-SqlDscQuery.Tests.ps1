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

        It 'Should report only the connection error and let the caller continue without a result' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Invoke-SqlDscQuery @mockQueryParameters }

            $result.Output.Count | Should-Be 0

            # Attempting database access without a connection would report another error.
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception | Should-HaveType ([System.InvalidOperationException])
            $result.Errors[0].Exception.Message | Should-Be 'Connection failed'
            $result.Errors[0].Exception.InnerException | Should-HaveType ([System.TimeoutException])
            ($result.Errors[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'CS0002'
            $result.Continued | Should-BeTrue

            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName ConvertTo-RedactedText
        }

        It 'Should let a typed catch handle the connection error with ErrorAction Stop' {
            $records = @(
                try
                {
                    Invoke-SqlDscQuery @mockQueryParameters -ErrorAction 'Stop'
                    'Unexpected continuation'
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

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName   = 'ByServerName'
            # cSpell: disable-next
            MockExpectedParameters = '-DatabaseName <string> -Query <string> [-ServerName <string>] [-InstanceName <string>] [-Credential <pscredential>] [-LoginType <string>] [-Encrypt] [-PassThru] [-StatementTimeout <int>] [-RedactText <string[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName   = 'ByServerObject'
            # cSpell: disable-next
            MockExpectedParameters = '-ServerObject <Server> -DatabaseName <string> -Query <string> [-PassThru] [-StatementTimeout <int>] [-RedactText <string[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Invoke-SqlDscQuery').ParameterSets

        $result = $result |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name       = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name       = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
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
