[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscInstalledInstance' -Tag 'Public' {
    Context 'When Get-ChildItem fails' {
        BeforeAll {
            Mock -CommandName Get-ChildItem -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should report the read error and let the caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Get-SqlDscInstalledInstance -InstanceName 'SSRS' -ServiceType 'ReportingServices' }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.Message | Should-Be 'Access denied'
            $result.Continued | Should-BeTrue
        }

        It 'Should pass the original exception to a guarded caller' {
            $failure = $null
            $result = $null

            try
            {
                $result = Get-SqlDscInstalledInstance -InstanceName 'SSRS' -ServiceType 'ReportingServices' -ErrorAction 'Stop'
            }
            catch [System.UnauthorizedAccessException]
            {
                $failure = $_
            }

            $failure.Exception.Message | Should-Be 'Access denied'
            $result | Should-BeNull
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[[-InstanceName] <string>] [[-ServiceType] <string[]>] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Get-SqlDscInstalledInstance').ParameterSets |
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
            $result = Invoke-DefaultErrorAction -ScriptBlock { Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'GSDII0001,Get-SqlDscInstalledInstance'
            $result.Errors[0].TargetObject | Should-Be 'SSRS'
            $result.Output.Count | Should-Be 1
            $result.Output[0].InstanceId | Should-Be 'PBIRS'
            $result.Continued | Should-BeTrue
        }

        It 'Should stop discovery with ErrorAction Stop' {
            $failure = $null
            $result = $null

            try
            {
                $result = Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -ErrorAction 'Stop'
            }
            catch
            {
                $failure = $_
            }

            $failure.FullyQualifiedErrorId | Should-Be 'GSDII0001,Get-SqlDscInstalledInstance'
            $result | Should-BeNull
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
