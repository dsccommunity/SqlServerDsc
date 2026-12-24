[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Connect-SqlDscDatabaseEngine' -Tag 'Public' {
    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Connect-SqlDscDatabaseEngine').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'Connect-SqlDscDatabaseEngine'
            MockParameterSetName   = 'SqlServer'
            # cSpell: disable-next
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [-Protocol <string>] [-Port <ushort>] [-StatementTimeout <int>] [-Encrypt] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Connect-SqlDscDatabaseEngine'
            MockParameterSetName   = 'SqlServerWithCredential'
            # cSpell: disable-next
            MockExpectedParameters = '-Credential <pscredential> [-ServerName <string>] [-InstanceName <string>] [-LoginType <string>] [-Protocol <string>] [-Port <ushort>] [-StatementTimeout <int>] [-Encrypt] [<CommonParameters>]'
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

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'Connect-SqlDscDatabaseEngine'
            MockParameterSetName   = 'SqlServer'
            # cSpell: disable-next
            MockExpectedParameters = '[-ServerName <string>] [-InstanceName <string>] [-Protocol <string>] [-Port <uint16>] [-StatementTimeout <int>] [-Encrypt] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'Connect-SqlDscDatabaseEngine'
            MockParameterSetName   = 'SqlServerWithCredential'
            # cSpell: disable-next
            MockExpectedParameters = '-Credential <pscredential> [-ServerName <string>] [-InstanceName <string>] [-LoginType <string>] [-Protocol <string>] [-Port <uint16>] [-StatementTimeout <int>] [-Encrypt] [<CommonParameters>]'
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

    It 'Should use SqlServer as the default parameter set' {
        (Get-Command -Name 'Connect-SqlDscDatabaseEngine').DefaultParameterSet | Should-Be 'SqlServer'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Connect-SqlDscDatabaseEngine'
            MockParameterName  = 'LoginType'
            MockExpectedValues = @('WindowsUser', 'SqlLogin')
        }
        @{
            MockCommandName    = 'Connect-SqlDscDatabaseEngine'
            MockParameterName  = 'Protocol'
            MockExpectedValues = @('tcp', 'np', 'lpc')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
        @{
            MockCommandName   = 'Connect-SqlDscDatabaseEngine'
            MockParameterName = 'Port'
            MockMinimum       = 1
            MockMaximum       = 65535
        }
    ) {
        $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

        $mockValidateRange.MinRange | Should-Be $MockMinimum
        $mockValidateRange.MaxRange | Should-Be $MockMaximum
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Connect-SqlDscDatabaseEngine').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Server')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When connecting to an instance' {
        BeforeAll {
            Mock -CommandName Connect-Sql

            $mockCredentials = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
                'COMPANY\SqlAdmin',
                ('dummyPassW0rd' | ConvertTo-SecureString -AsPlainText -Force)
            )
        }

        It 'Should call the correct mock with the expected parameters' {
            $mockConnectSqlDscDatabaseEngineParameters = @{
                ServerName       = 'MyServer'
                InstanceName     = 'MyInstance'
                Credential       = $mockCredentials
                LoginType        = 'WindowsUser'
                StatementTimeout = 800
            }

            Connect-SqlDscDatabaseEngine @mockConnectSqlDscDatabaseEngineParameters

            Should-Invoke -CommandName Connect-Sql -ParameterFilter {
                $ServerName -eq 'MyServer' -and
                $InstanceName -eq 'MyInstance' -and
                $Credential -eq $mockCredentials -and
                $LoginType -eq 'WindowsUser' -and
                $StatementTimeout -eq 800
            }
        }

        It 'Should pass Protocol parameter to Connect-Sql' {
            $mockConnectSqlDscDatabaseEngineParameters = @{
                ServerName   = 'MyServer'
                InstanceName = 'MyInstance'
                Protocol     = 'tcp'
            }

            Connect-SqlDscDatabaseEngine @mockConnectSqlDscDatabaseEngineParameters

            Should-Invoke -CommandName Connect-Sql -ParameterFilter {
                $ServerName -eq 'MyServer' -and
                $InstanceName -eq 'MyInstance' -and
                $Protocol -eq 'tcp'
            }
        }

        It 'Should pass Port parameter to Connect-Sql' {
            $mockConnectSqlDscDatabaseEngineParameters = @{
                ServerName   = 'MyServer'
                InstanceName = 'MSSQLSERVER'
                Port         = 1433
            }

            Connect-SqlDscDatabaseEngine @mockConnectSqlDscDatabaseEngineParameters

            Should-Invoke -CommandName Connect-Sql -ParameterFilter {
                $ServerName -eq 'MyServer' -and
                $InstanceName -eq 'MSSQLSERVER' -and
                $Port -eq 1433
            }
        }

        It 'Should pass both Protocol and Port parameters to Connect-Sql' {
            $mockConnectSqlDscDatabaseEngineParameters = @{
                ServerName   = '192.168.1.1'
                InstanceName = 'MyInstance'
                Protocol     = 'tcp'
                Port         = 50200
            }

            Connect-SqlDscDatabaseEngine @mockConnectSqlDscDatabaseEngineParameters

            Should-Invoke -CommandName Connect-Sql -ParameterFilter {
                $ServerName -eq '192.168.1.1' -and
                $InstanceName -eq 'MyInstance' -and
                $Protocol -eq 'tcp' -and
                $Port -eq 50200
            }
        }
    }
}
