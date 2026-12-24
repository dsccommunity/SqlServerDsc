<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Get-PrimaryReplicaServerObject' -Tag 'GetPrimaryReplicaServerObject' {
    BeforeEach {
        $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
        $mockServerObject.DomainInstanceName = 'Server1'

        $mockAvailabilityGroup = New-Object -TypeName Microsoft.SqlServer.Management.Smo.AvailabilityGroup
        $mockAvailabilityGroup.PrimaryReplicaServerName = 'Server1'

        $mockConnectSql = {
            param
            (
                [Parameter()]
                [System.String]
                $ServerName,

                [Parameter()]
                [System.String]
                $InstanceName
            )

            $mock = @(
                (
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'DomainInstanceName' -Value $ServerName -PassThru
                )
            )

            # Type the mock as a server object
            $mock.PSObject.TypeNames.Insert(0, 'Microsoft.SqlServer.Management.Smo.Server')

            return $mock
        }

        Mock -CommandName Connect-SQL -MockWith $mockConnectSql
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-PrimaryReplicaServerObject').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-PrimaryReplicaServerObject'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-AvailabilityGroup] <AvailabilityGroup> [<CommonParameters>]'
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
    }

    Context 'When the supplied server object is the primary replica' {
        It 'Should return the same server object that was supplied' {
            $result = Get-PrimaryReplicaServerObject -ServerObject $mockServerObject -AvailabilityGroup $mockAvailabilityGroup

            $result.DomainInstanceName | Should-Be $mockServerObject.DomainInstanceName
            $result.DomainInstanceName | Should-Be $mockAvailabilityGroup.PrimaryReplicaServerName

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 0
        }

        It 'Should return the same server object that was supplied when the PrimaryReplicaServerNameProperty is empty' {
            $mockAvailabilityGroup.PrimaryReplicaServerName = ''

            $result = Get-PrimaryReplicaServerObject -ServerObject $mockServerObject -AvailabilityGroup $mockAvailabilityGroup

            $result.DomainInstanceName | Should-Be $mockServerObject.DomainInstanceName
            $result.DomainInstanceName | Should-NotBe $mockAvailabilityGroup.PrimaryReplicaServerName

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 0
        }
    }

    Context 'When the supplied server object is not the primary replica' {
        It 'Should the server object of the primary replica' {
            $mockAvailabilityGroup.PrimaryReplicaServerName = 'Server2'

            $result = Get-PrimaryReplicaServerObject -ServerObject $mockServerObject -AvailabilityGroup $mockAvailabilityGroup

            $result.DomainInstanceName | Should-NotBe $mockServerObject.DomainInstanceName
            $result.DomainInstanceName | Should-Be $mockAvailabilityGroup.PrimaryReplicaServerName

            Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
        }
    }
}
