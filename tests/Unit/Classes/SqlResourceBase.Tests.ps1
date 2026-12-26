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

Describe 'SqlResourceBase\NewExportInstance()' -Tag 'NewExportInstance' {
    Context 'When a key or mandatory property is missing or null' {
        It 'Should identify the required property <MockName>' -ForEach @(
            @{
                MockName       = 'InstanceName'
                MockProperties = @{ LoggingLevel = 'Normal' }
            }
            @{
                MockName       = 'InstanceName'
                MockProperties = @{
                    InstanceName = $null
                    LoggingLevel = 'Normal'
                }
            }
            @{
                MockName       = 'LoggingLevel'
                MockProperties = @{ InstanceName = 'Finance' }
            }
        ) {
            InModuleScope -Parameters @{
                MockName       = $MockName
                MockProperties = $MockProperties
            } -ScriptBlock {
                $mockResource = [SqlDatabaseMailConfiguration]::new()
                $mockMessage = $mockResource.localizedData.SqlResourceBase_MissingExportProperty -f @(
                    $MockName, 'SqlDatabaseMailConfiguration'
                )

                Set-StrictMode -Version 1.0
                $null = { $mockResource.NewExportInstance($MockProperties) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage $mockMessage
            }
        }
    }

    Context 'When the constructor supplies defaults' {
        BeforeAll {
            $mockClass = @'
using module SqlServerDsc

class MockExportDefaults : SqlDatabaseMailProfile
{
    [DscProperty(Mandatory)]
    [Nullable[System.Boolean]] $Enabled

    [DscProperty(Mandatory)]
    [Nullable[System.Int32]] $Count

    [DscProperty(Mandatory)]
    [System.Security.SecureString] $Token = [System.Security.SecureString]::new()

    [DscProperty()]
    [System.Object[]] $Metadata = @('first', [PSCredential]::Empty)

    MockExportDefaults()
    {
        $this.Ensure = 'Absent'
        $this.Credential = [PSCredential]::Empty
    }

    hidden [void] ImportLocalization([System.String] $basePath)
    {
        $this.localizedData = [SqlResourceBase]::new().localizedData
    }
}

[MockExportDefaults]::new()
'@
            $mockResource = InModuleScope -ScriptBlock ([System.Management.Automation.ScriptBlock]::Create($mockClass))
        }

        It 'Should reject a credential in a default array' {
            InModuleScope -Parameters @{ MockResource = $mockResource } -ScriptBlock {
                $mockMessage = $MockResource.localizedData.SqlResourceBase_SensitiveExportValue -f 'Metadata', 'MockExportDefaults'
                $mockProperties = @{
                    InstanceName = 'Finance'
                    ProfileName  = 'Alerts'
                    Enabled      = $false
                    Count        = 0
                }

                Set-StrictMode -Version 1.0
                $null = { $MockResource.NewExportInstance($mockProperties) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage $mockMessage
            }
        }

        It 'Should default to Present, clear credentials and preserve false and zero' {
            InModuleScope -Parameters @{ MockResource = $mockResource } -ScriptBlock {
                $mockProperties = @{
                    InstanceName = 'Finance'
                    ProfileName  = 'Alerts'
                    Enabled      = $false
                    Count        = 0
                    Metadata     = @()
                }

                Set-StrictMode -Version 1.0
                $mockResult = $MockResource.NewExportInstance($mockProperties)

                $mockResult.Ensure | Should-Be ([Ensure]::Present)
                ($null -eq $mockResult.Credential) | Should-BeTrue
                ($null -eq $mockResult.Token) | Should-BeTrue
                $mockResult.Enabled | Should-BeFalse
                $mockResult.Count | Should-Be 0
            }
        }

        It 'Should preserve an explicit Ensure value' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlDatabaseMailProfile]::new()

                Set-StrictMode -Version 1.0
                $mockResult = $mockResource.NewExportInstance(@{
                    InstanceName = 'Finance'
                    ProfileName  = 'Alerts'
                    Ensure       = 'Absent'
                })

                $mockResult.Ensure | Should-Be ([Ensure]::Absent)
            }
        }
    }

    Context 'When a resource selects properties for export' {
        It 'Should reject a credential property even if the caller supplies a null value' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlResourceBase]::new()
                $mockMessage = $mockResource.localizedData.SqlResourceBase_InvalidExportProperty -f 'Credential', 'SqlResourceBase'

                Set-StrictMode -Version 1.0
                $null = { $mockResource.NewExportInstance(@{ Credential = $null }) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }
        }

        It 'Should reject a credential passed to a string property before conversion' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlResourceBase]::new()
                $mockCredential = [PSCredential]::new('private-login', [System.Security.SecureString]::new())
                $mockMessage = $mockResource.localizedData.SqlResourceBase_SensitiveExportValue -f 'ServerName', 'SqlResourceBase'

                Set-StrictMode -Version 1.0
                $mockError = { $mockResource.NewExportInstance(@{ ServerName = $mockCredential }) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage $mockMessage

                $mockError.Exception.Message | Should-NotBeLikeString '*private-login*'
            }
        }

        It 'Should reject secure strings in a collection' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlResourceBase]::new()
                $mockValues = @('first', [System.Security.SecureString]::new())
                $mockMessage = $mockResource.localizedData.SqlResourceBase_SensitiveExportValue -f 'ServerName', 'SqlResourceBase'

                Set-StrictMode -Version 1.0
                $null = { $mockResource.NewExportInstance(@{ ServerName = $mockValues }) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage $mockMessage
            }
        }

        It 'Should reject the internal connection object' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlResourceBase]::new()
                $mockMessage = $mockResource.localizedData.SqlResourceBase_InvalidExportProperty -f @(
                    'SqlServerObject', 'SqlResourceBase'
                )

                Set-StrictMode -Version 1.0
                $null = { $mockResource.NewExportInstance(@{ SqlServerObject = [System.Object]::new() }) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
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
