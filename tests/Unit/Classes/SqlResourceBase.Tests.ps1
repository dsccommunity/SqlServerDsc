<#
    .SYNOPSIS
        Unit test for SqlResourceBase class.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlResourceBase' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = [SqlResourceBase]::new()
            }
        }

        It 'Should have a default constructor' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlResourceBase]::new()
                $instance | Should-BeTruthy
                $instance.SqlServerObject | Should-BeFalsy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlResourceBase]::new()
                $instance.GetType().Name | Should-Be 'SqlResourceBase'
            }
        }
    }
}

Describe 'SqlResourceBase\AssertExportFilter()' -Tag 'AssertExportFilter' {
    Context 'When a filter contains a blank name' {
        It 'Should reject blank <MockName> instead of exporting all matches' -ForEach @(
            @{
                MockName  = 'ServerName'
                MockValue = ' '
            }
            @{
                MockName  = 'InstanceName'
                MockValue = ''
            }
            @{
                MockName  = 'ProfileName'
                MockValue = ' '
            }
            @{
                MockName  = 'AccountName'
                MockValue = ''
            }
        ) {
            InModuleScope -Parameters @{
                MockName  = $MockName
                MockValue = $MockValue
            } -ScriptBlock {
                $mockFilter = [SqlDatabaseMailProfileAccount]::new()
                $mockFilter.$MockName = $MockValue
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_BlankExportFilter -f $MockName

                Set-StrictMode -Version 1.0
                $null = { $mockFilter.AssertExportFilter() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }

    Context 'When a filter sets a property that cannot select an object' {
        It 'Should reject the unsupported filter <MockName>' -ForEach @(
            @{
                MockName  = 'EnableSsl'
                MockValue = $false
            }
            @{
                MockName  = 'Ensure'
                MockValue = 'Absent'
            }
            @{
                MockName  = 'Description'
                MockValue = ''
            }
        ) {
            InModuleScope -Parameters @{
                MockName  = $MockName
                MockValue = $MockValue
            } -ScriptBlock {
                $mockFilter = [SqlDatabaseMailAccount]::new()
                $mockFilter.$MockName = $MockValue
                $mockMessage = $mockFilter.localizedData.SqlResourceBase_UnsupportedExportFilter -f $MockName, 'SqlDatabaseMailAccount'

                Set-StrictMode -Version 1.0
                $null = { $mockFilter.AssertExportFilter() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }
    }
}

Describe 'SqlResourceBase\GetServerObject()' -Tag 'GetServerObject' {
    Context 'When the connection fails' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                throw 'Connection failed'
            }
        }

        It 'Should propagate the error without caching a connection' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlResourceBase] @{ InstanceName = 'MSSQLSERVER' }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.GetServerObject() } |
                    Should-Throw -ExceptionMessage '*Connection failed*'

                $mockResource.SqlServerObject | Should-BeFalsy
            }
        }
    }

    Context 'When the connection reports an error after returning a server object' {
        BeforeAll {
            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
                $ErrorActionPreference = $PesterBoundParameters.ErrorAction
                $mockErrorParameters = @{
                    Exception         = [System.InvalidOperationException]::new('Connection failed')
                    Message           = 'The connection timed out.'
                    RecommendedAction = 'Check the SQL Server port.'
                    ErrorId           = 'CS0002'
                    Category          = 'InvalidOperation'
                }

                Write-Error @mockErrorParameters
            }
        }

        It 'Should report the resource and preserve the connection error without caching the server' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabase] @{
                    Name         = 'Sales'
                    ServerName   = 'sql-host'
                    InstanceName = 'NamedInstance'
                }
                $mockExpectedMessage = $mockResource.localizedData.SqlResourceBase_ConnectionFailed -f @(
                    'SqlDatabase', 'sql-host', 'NamedInstance', 'The connection timed out.'
                )

                Set-StrictMode -Version 1.0
                $mockFailure = { $mockResource.GetServerObject() } | Should-Throw -AllowNonTerminatingError

                ($mockFailure.FullyQualifiedErrorId -split ',')[0] | Should-Be 'CS0002'
                $mockFailure.ErrorDetails.Message | Should-Be $mockExpectedMessage
                $mockFailure.ErrorDetails.RecommendedAction | Should-Be 'Check the SQL Server port.'
                $mockFailure.Exception.Message | Should-BeLikeString '*Connection failed*'
                $mockResource.SqlServerObject | Should-BeNull
            }
        }
    }

    Context 'When a server object does not exist' {
        BeforeAll {
            $mockSqlResourceBaseInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                [SqlResourceBase]::new()
            }

            Mock -CommandName Connect-SqlDscDatabaseEngine -MockWith {
                return [Microsoft.SqlServer.Management.Smo.Server]::new()
            }
        }

        It 'Should call the correct mock' {
            $result = $mockSqlResourceBaseInstance.GetServerObject()

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Server'

            Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -Scope It -Times 1
        }

        Context 'When property Credential is used' {
            BeforeAll {
                $mockSqlResourceBaseInstance = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    [SqlResourceBase]::new()
                }

                $mockSqlResourceBaseInstance.Credential = [System.Management.Automation.PSCredential]::new(
                    'MyCredentialUserName',
                    [SecureString]::new()
                )
            }

            It 'Should call the correct mock' {
                $result = $mockSqlResourceBaseInstance.GetServerObject()

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Server'

                Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -contains 'Credential'
                } -Scope It -Times 1
            }
        }

        Context 'When property Protocol is used' {
            BeforeAll {
                $mockSqlResourceBaseInstance = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    [SqlResourceBase]::new()
                }

                $mockSqlResourceBaseInstance.Protocol = 'tcp'
            }

            It 'Should call the correct mock' {
                $result = $mockSqlResourceBaseInstance.GetServerObject()

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Server'

                Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -contains 'Protocol'
                } -Scope It -Times 1
            }
        }

        Context 'When property Port is used' {
            BeforeAll {
                $mockSqlResourceBaseInstance = InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    [SqlResourceBase]::new()
                }

                $mockSqlResourceBaseInstance.Port = 1433
            }

            It 'Should call the correct mock' {
                $result = $mockSqlResourceBaseInstance.GetServerObject()

                $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Server'

                Should-Invoke -CommandName Connect-SqlDscDatabaseEngine -Exactly -ParameterFilter {
                    $PesterBoundParameters.Keys -contains 'Port'
                } -Scope It -Times 1
            }
        }
    }

    Context 'When a server object already exist' {
        BeforeAll {
            $mockSqlResourceBaseInstance = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                [SqlResourceBase]::new()
            }

            $mockSqlResourceBaseInstance.SqlServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            Mock -CommandName Connect-SqlDscDatabaseEngine
        }

        It 'Should call the correct mock' {
            $result = $mockSqlResourceBaseInstance.GetServerObject()
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Server'

            Should-NotInvoke -CommandName Connect-SqlDscDatabaseEngine -Scope It
        }
    }
}
