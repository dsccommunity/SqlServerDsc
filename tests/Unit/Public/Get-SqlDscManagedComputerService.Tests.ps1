[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscManagedComputerService' -Tag 'Public' {
    Context 'When Get-SqlDscManagedComputer fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscManagedComputer -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscManagedComputerService -ServiceType 'DatabaseEngine' } |
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    BeforeAll {
        Mock -CommandName Get-SqlDscManagedComputer -MockWith {
            return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer' |
                Add-Member -MemberType 'ScriptProperty' -Name 'Services' -Value {
                    return @(
                        @{
                            Name = 'SQLBrowser'
                            Type = 'SqlBrowser'
                        }
                        @{
                            Name = 'MSSQL$SQL2022'
                            Type = 'SqlServer'
                        }
                        @{
                            Name = 'MSSQLSERVER'
                            Type = 'SqlServer'
                        }
                    )
                } -PassThru -Force
            }
    }

    Context 'When getting all the services on the current managed computer' {
        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputerService

            $result | Should-BeCollection -Count 3
            $result.Name | Should-ContainCollection 'MSSQL$SQL2022'
            $result.Name | Should-ContainCollection 'SQLBrowser'
            $result.Name | Should-ContainCollection 'MSSQLSERVER'

            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting all the services on the specified managed computer' {
        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputerService -ServerName 'localhost'

            $result | Should-BeCollection -Count 3
            $result.Name | Should-ContainCollection 'MSSQL$SQL2022'
            $result.Name | Should-ContainCollection 'SQLBrowser'
            $result.Name | Should-ContainCollection 'MSSQLSERVER'

            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Scope It -Times 1
        }

        Context 'When passing parameter ManagedComputerObject over the pipeline' {
            It 'Should return the correct values' {
                $managedComputerObject1 = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new('localhost')

                $managedComputerObject1 |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Services' -Value {
                        return @(
                            @{
                                Name = 'SQLBrowser'
                                Type = 'SqlBrowser'
                            }
                            @{
                                Name = 'MSSQL$SQL2022'
                                Type = 'SqlServer'
                            }
                        )
                    } -PassThru -Force

                $managedComputerObject2 = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new('localhost')

                $managedComputerObject2 |
                    Add-Member -MemberType 'ScriptProperty' -Name 'Services' -Value {
                        return @(
                            @{
                                Name = 'MSSQLSERVER'
                                Type = 'SqlServer'
                            }
                        )
                    } -PassThru -Force

                $result = @(
                    $managedComputerObject1
                    $managedComputerObject2
                 ) | Get-SqlDscManagedComputerService

                $result | Should-BeCollection -Count 3
                $result.Name | Should-ContainCollection 'MSSQL$SQL2022'
                $result.Name | Should-ContainCollection 'SQLBrowser'
                $result.Name | Should-ContainCollection 'MSSQLSERVER'

                Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Scope It -Times 0
            }
        }
    }

    Context 'When getting a specific services' {
        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputerService -ServiceType 'DatabaseEngine'

            $result | Should-BeCollection -Count 2
            $result.Name | Should-ContainCollection 'MSSQL$SQL2022'
            $result.Name | Should-ContainCollection 'MSSQLSERVER'

            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Scope It -Times 1
        }
    }

    Context 'When getting a specific instance' {
        It 'Should return the correct values' {
            $result = Get-SqlDscManagedComputerService -InstanceName 'SQL2022'

            $result | Should-BeCollection -Count 1
            $result.Name | Should-ContainCollection 'MSSQL$SQL2022'

            Should-Invoke -CommandName Get-SqlDscManagedComputer -Exactly -Scope It -Times 1
        }
    }
}
