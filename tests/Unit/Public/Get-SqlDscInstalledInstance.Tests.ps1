[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscInstalledInstance' -Tag 'Public' {
    Context 'When Get-ChildItem fails' {
        BeforeAll {
            Mock -CommandName Get-ChildItem -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should pass the original exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscInstalledInstance -InstanceName 'SSRS' -ServiceType 'ReportingServices' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Get-SqlDscInstalledInstance').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Get-SqlDscInstalledInstance'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[[-InstanceName] <string>] [[-ServiceType] <string[]>] [<CommonParameters>]'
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

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Get-SqlDscInstalledInstance'
            MockParameterName  = 'ServiceType'
            MockExpectedValues = @('DatabaseEngine', 'AnalysisServices', 'ReportingServices')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscInstalledInstance').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object[]') -IgnoreOrder
    }

    Context 'When the first SQL Server installation has not created the Instance Names key' {
        BeforeAll {
            Mock -CommandName Get-ChildItem -MockWith {
                throw [System.Management.Automation.ItemNotFoundException]::new()
            }
        }

        It 'Should return no Reporting Services instance' {
            $result = Get-SqlDscInstalledInstance -InstanceName 'SSRS' -ServiceType 'ReportingServices' -ErrorAction 'Stop'

            $result | Should-BeNull
        }
    }

    Context 'When no SQL Server instances are installed' {
        BeforeAll {
            Mock -CommandName Get-ChildItem -ParameterFilter {
                $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names'
            } -MockWith { return @() }
        }

        It 'Should return an empty array' {
            $result = Get-SqlDscInstalledInstance
            $result | Should-BeFalsy
        }
    }

    BeforeDiscovery {
        $mockRegistrationFailures = @(
            @{
                MockOperation     = 'GetValueNames'
                MockMessage       = 'Cannot list instances'
                MockExpectedReads = 0
            }
            @{
                MockOperation     = 'GetValue'
                MockMessage       = 'Cannot read instance'
                MockExpectedReads = 1
            }
        )
    }

    Context 'When <MockOperation> fails for the second registration' -ForEach $mockRegistrationFailures {
        BeforeAll {
            Mock -CommandName Get-ChildItem -MockWith { return $mockKeys }
        }

        BeforeEach {
            $mockKeys = foreach ($mockName in @('First', 'Second', 'Third'))
            {
                $mockKey = [PSCustomObject] @{
                    PSChildName = 'RS'
                    MockName    = $mockName
                    MockLists   = 0
                    MockReads   = 0
                    MockFailure = $MockOperation
                }

                $mockKey | Add-Member -MemberType ScriptMethod -Name GetValueNames -Value {
                    $this.MockLists++

                    if ($this.MockName -eq 'Second' -and $this.MockFailure -eq 'GetValueNames')
                    {
                        throw 'Cannot list instances'
                    }

                    return $this.MockName
                }

                $mockKey | Add-Member -MemberType ScriptMethod -Name GetValue -Value {
                    param ($mockInstanceName)

                    $this.MockReads++

                    if ($mockInstanceName -eq 'Second')
                    {
                        throw 'Cannot read instance'
                    }

                    return $mockInstanceName
                }

                $mockKey
            }
        }

        It 'Should return only the first and third registrations with ErrorAction Continue' {
            $mockResult = @(Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.GetBaseException().Message | Should-Be $MockMessage
            $mockResult[1].InstanceId | Should-Be 'First'
            $mockResult[2].InstanceId | Should-Be 'Third'
            $mockKeys[0].MockReads | Should-Be 1
            $mockKeys[1].MockLists | Should-Be 1
            $mockKeys[1].MockReads | Should-Be $MockExpectedReads
            $mockKeys[2].MockLists | Should-Be 1
            $mockKeys[2].MockReads | Should-Be 1
        }

        It 'Should skip the third registration with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be $MockMessage
            $mockResult.Count | Should-Be 0
            $mockKeys[0].MockReads | Should-Be 1
            $mockKeys[1].MockLists | Should-Be 1
            $mockKeys[1].MockReads | Should-Be $MockExpectedReads
            $mockKeys[2].MockLists | Should-Be 0
            $mockKeys[2].MockReads | Should-Be 0
        }
    }

    Context 'When a Reporting Services registration is missing an instance ID' {
        BeforeAll {
            $mockRegistryItem = [PSCustomObject] @{
                PSChildName = 'RS'
            } |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValueNames' -Value {
                    return @('SSRS', 'PBIRS')
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValue' -Value {
                    param ($Name)

                    if ($Name -eq 'PBIRS')
                    {
                        return 'PBIRS'
                    }
                } -PassThru

            Mock -CommandName Get-ChildItem -MockWith {
                return $mockRegistryItem
            }
        }

        It 'Should report the incomplete registration and return the next valid instance' {
            $mockResult = @(Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSDII0001,Get-SqlDscInstalledInstance'
            $mockResult[0].TargetObject | Should-Be 'SSRS'
            $mockResult[1].InstanceId | Should-Be 'PBIRS'
        }

        It 'Should stop discovery with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw

            $mockError.FullyQualifiedErrorId | Should-Be 'GSDII0001,Get-SqlDscInstalledInstance'
            $mockOutput.Count | Should-Be 0
        }
    }

    Context 'When SQL Server instances are installed' {
        BeforeEach {
            $mockSQLRegistryItem = [PSCustomObject] @{
                PSChildName   = 'SQL'
            }

            $mockSQLRegistryItem = $mockSQLRegistryItem |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValueNames' -Value {
                    return @(
                        'MSSQLSERVER'
                        'NAMED1'
                    )
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValue' -Value {
                    param($name)
                    if ($name -eq 'MSSQLSERVER')
                    {
                        return 'MSSQL14.MSSQLSERVER'
                    }
                    elseif ($name -eq 'NAMED1')
                    {
                        return 'MSSQL14.NAMED1'
                    }
                } -PassThru -Force

            $mockOLAPRegistryItem = [PSCustomObject] @{
                PSChildName   = 'OLAP'
            }

            # cSpell: ignore MSAS
            $mockOLAPRegistryItem = $mockOLAPRegistryItem |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValueNames' -Value {
                    return @(
                        'MSSQLSERVER'
                        'NAMED2'
                    )
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValue' -Value {
                    param($name)
                    if ($name -eq 'MSSQLSERVER')
                    {
                        return 'MSAS14.MSSQLSERVER'
                    }
                    elseif ($name -eq 'NAMED2')
                    {
                        return 'MSAS14.NAMED2'
                    }
                } -PassThru -Force

            $mockRSRegistryItem = [PSCustomObject] @{
                PSChildName   = 'RS'
            }

            # cSpell: ignore MSRS
            $mockRSRegistryItem = $mockRSRegistryItem |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValueNames' -Value {
                    return @(
                        'NAMED2'
                    )
                } -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'GetValue' -Value {
                    param($name)
                    if ($name -eq 'NAMED2')
                    {
                        return 'MSRS14.NAMED2'
                    }
                } -PassThru -Force
        }

        Context 'When all service types are installed' {
            BeforeAll {
                Mock -CommandName Get-ChildItem -ParameterFilter {
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names'
                } -MockWith {
                    return @($mockSQLRegistryItem, $mockOLAPRegistryItem, $mockRSRegistryItem)
                }
            }

            It 'Should return all instances' {
                $result = Get-SqlDscInstalledInstance
                $result | Should-BeCollection -Count 5
                $result.Where({ $_.ServiceType -eq 'DatabaseEngine' }) | Should-BeCollection -Count 2
                $result.Where({ $_.ServiceType -eq 'AnalysisServices' }) | Should-BeCollection -Count 2
                $result.Where({ $_.ServiceType -eq 'ReportingServices' }) | Should-BeCollection -Count 1
            }
        }

        Context 'When filtering by InstanceName' {
            BeforeAll {
                Mock -CommandName Get-ChildItem -ParameterFilter {
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names'
                } -MockWith {
                    return @($mockSQLRegistryItem, $mockOLAPRegistryItem, $mockRSRegistryItem)
                }
            }

            It 'Should return only instances matching the specified name' {
                $result = Get-SqlDscInstalledInstance -InstanceName 'MSSQLSERVER'
                $result | Should-BeCollection -Count 2
                $result | ForEach-Object -Process {
                    $_.InstanceName | Should-Be 'MSSQLSERVER'
                }
            }

            It 'Should return only the specified named instance' {
                $result = Get-SqlDscInstalledInstance -InstanceName 'NAMED1'
                $result | Should-BeCollection -Count 1
                $result.InstanceName | Should-Be 'NAMED1'
                $result.ServiceType | Should-Be 'DatabaseEngine'
            }
        }

        Context 'When filtering by ServiceType' {
            BeforeAll {
                Mock -CommandName Get-ChildItem -ParameterFilter {
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names'
                } -MockWith {
                    return @($mockSQLRegistryItem, $mockOLAPRegistryItem, $mockRSRegistryItem)
                }
            }

            It 'Should return only DatabaseEngine instances' {
                $result = Get-SqlDscInstalledInstance -ServiceType 'DatabaseEngine'
                $result | Should-BeCollection -Count 2
                $result | ForEach-Object -Process {
                    $_.ServiceType | Should-Be 'DatabaseEngine'
                }
            }

            It 'Should return only AnalysisServices instances' {
                $result = Get-SqlDscInstalledInstance -ServiceType 'AnalysisServices'
                $result | Should-BeCollection -Count 2
                $result | ForEach-Object -Process {
                    $_.ServiceType | Should-Be 'AnalysisServices'
                }
            }

            It 'Should return only ReportingServices instances' {
                $result = Get-SqlDscInstalledInstance -ServiceType 'ReportingServices'
                $result | Should-BeCollection -Count 1
                $result.ServiceType | Should-Be 'ReportingServices'
            }

            It 'Should return multiple service types when specified' {
                $result = Get-SqlDscInstalledInstance -ServiceType 'DatabaseEngine', 'ReportingServices'
                $result | Should-BeCollection -Count 3
                $result.ServiceType | Should-ContainCollection 'DatabaseEngine'
                $result.ServiceType | Should-ContainCollection 'ReportingServices'
            }
        }

        Context 'When filtering by both InstanceName and ServiceType' {
            BeforeAll {
                Mock -CommandName Get-ChildItem -ParameterFilter {
                    $Path -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names'
                } -MockWith {
                    return @($mockSQLRegistryItem, $mockOLAPRegistryItem, $mockRSRegistryItem)
                }
            }

            It 'Should return only instances matching both filters' {
                $result = Get-SqlDscInstalledInstance -InstanceName 'MSSQLSERVER' -ServiceType 'DatabaseEngine'
                $result | Should-BeCollection -Count 1
                $result.InstanceName | Should-Be 'MSSQLSERVER'
                $result.ServiceType | Should-Be 'DatabaseEngine'
            }
        }
    }
}
