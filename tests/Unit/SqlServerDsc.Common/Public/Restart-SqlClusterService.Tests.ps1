<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Restart-SqlClusterService' -Tag 'RestartSqlClusterService' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Restart-SqlClusterService').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
            @{
                MockCommandName        = 'Restart-SqlClusterService'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-InstanceName] <string> [[-Timeout] <uint>] [[-OwnerNode] <string[]>] [<CommonParameters>]'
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
                MockCommandName        = 'Restart-SqlClusterService'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-InstanceName] <string> [[-Timeout] <uint32>] [[-OwnerNode] <string[]>] [<CommonParameters>]'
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
}

# The cluster operations require CIM on Windows.
Describe 'SqlServerDsc.Common\Restart-SqlClusterService' -Tag 'RestartSqlClusterService' -Skip:($IsLinux -or $IsMacOS) {
    Context 'When not clustered instance is found' {
        BeforeAll {
            Mock -CommandName Get-CimInstance
            Mock -CommandName Get-CimAssociatedInstance
            Mock -CommandName Invoke-CimMethod
        }

        It 'Should not restart any cluster resources' {
            InModuleScope -ScriptBlock {
                $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When clustered instance is offline' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                    InstanceName = 'MSSQLSERVER'
                }
                # Mock the resource to be online.
                $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 3 -TypeName 'Int32'

                return $mock
            }

            Mock -CommandName Get-CimAssociatedInstance
            Mock -CommandName Invoke-CimMethod
        }

        It 'Should not restart any cluster resources' {
            InModuleScope -ScriptBlock {
                $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 0

            Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'TakeOffline'
            } -Scope It -Times 0

            Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'BringOnline'
            } -Scope It -Times 0
        }
    }

    Context 'When restarting a Sql Server clustered instance' {
        Context 'When it is the default instance' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'MSSQLSERVER'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'

                    return $mock
                }

                Mock -CommandName Invoke-CimMethod
            }

            It 'Should restart SQL Server cluster resource and the SQL Agent cluster resource' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server Agent (MSSQLSERVER)'
                } -Scope It -Times 1
            }
        }

        Context 'When it is a named instance' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (DSCTEST)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'DSCTEST'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'

                    return $mock
                }

                Mock -CommandName Invoke-CimMethod
            }

            It 'Should restart SQL Server cluster resource and the SQL Agent cluster resource' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'DSCTEST' -ErrorAction 'Stop'
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (DSCTEST)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (DSCTEST)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server Agent (DSCTEST)'
                } -Scope It -Times 1
            }
        }
    }

    Context 'When restarting a Sql Server clustered instance and the SQL Agent is offline' {
        BeforeAll {
            Mock -CommandName Get-CimInstance -MockWith {
                $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                    InstanceName = 'MSSQLSERVER'
                }
                # Mock the resource to be online.
                $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'

                return $mock
            }

            Mock -CommandName Get-CimAssociatedInstance -MockWith {
                $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                # Mock the resource to be offline.
                $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 3 -TypeName 'Int32'

                return $mock
            }

            Mock -CommandName Invoke-CimMethod
        }

        It 'Should restart the SQL Server cluster resource and ignore the SQL Agent cluster resource online ' {
            InModuleScope -ScriptBlock {
                $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER'
            }

            Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

            Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
            } -Scope It -Times 1

            Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
            } -Scope It -Times 1
        }
    }

    Context 'When passing the parameter OwnerNode' {
        Context 'When both the SQL Server and SQL Agent cluster resources is owned by the current node' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'MSSQLSERVER'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE1' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                    # Mock the resource to be offline.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE1' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Invoke-CimMethod
            }

            It 'Should restart the SQL Server cluster resource and the SQL Agent cluster resource' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -OwnerNode @('NODE1')
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server Agent (MSSQLSERVER)'
                } -Scope It -Times 1
            }
        }

        Context 'When both the SQL Server and SQL Agent cluster resources is owned by the current node but the SQL Agent cluster resource is offline' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'MSSQLSERVER'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE1' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                    # Mock the resource to be offline.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 3 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE1' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Invoke-CimMethod
            }

            It 'Should only restart the SQL Server cluster resource' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -OwnerNode @('NODE1')
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server Agent (MSSQLSERVER)'
                } -Scope It -Times 0
            }
        }

        Context 'When only the SQL Server cluster resources is owned by the current node' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'MSSQLSERVER'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE1' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value "SQL Server Agent ($($InputObject.PrivateProperties.InstanceName))" -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server Agent' -TypeName 'String'
                    # Mock the resource to be offline.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE2' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Invoke-CimMethod
            }

            It 'Should only restart the SQL Server cluster resource' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -OwnerNode @('NODE1')
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server (MSSQLSERVER)'
                } -Scope It -Times 1

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline' -and $InputObject.Name -eq 'SQL Server Agent (MSSQLSERVER)'
                } -Scope It -Times 0
            }
        }

        Context 'When the SQL Server cluster resources is not owned by the current node' {
            BeforeAll {
                Mock -CommandName Get-CimInstance -MockWith {
                    $mock = New-Object -TypeName Microsoft.Management.Infrastructure.CimInstance -ArgumentList 'MSCluster_Resource', 'root/MSCluster'

                    $mock | Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQL Server (MSSQLSERVER)' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'Type' -Value 'SQL Server' -TypeName 'String'
                    $mock | Add-Member -MemberType NoteProperty -Name 'PrivateProperties' -Value @{
                        InstanceName = 'MSSQLSERVER'
                    }
                    # Mock the resource to be online.
                    $mock | Add-Member -MemberType NoteProperty -Name 'State' -Value 2 -TypeName 'Int32'
                    $mock | Add-Member -MemberType NoteProperty -Name 'OwnerNode' -Value 'NODE2' -TypeName 'String'

                    return $mock
                }

                Mock -CommandName Get-CimAssociatedInstance
                Mock -CommandName Invoke-CimMethod
            }

            It 'Should not restart any cluster resources' {
                InModuleScope -ScriptBlock {
                    $null = Restart-SqlClusterService -InstanceName 'MSSQLSERVER' -OwnerNode @('NODE1')
                }

                Should-Invoke -CommandName Get-CimInstance -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Get-CimAssociatedInstance -Exactly -Scope It -Times 0

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'TakeOffline'
                } -Scope It -Times 0

                Should-Invoke -CommandName Invoke-CimMethod -Exactly -ParameterFilter {
                    $MethodName -eq 'BringOnline'
                } -Scope It -Times 0
            }
        }
    }
}
