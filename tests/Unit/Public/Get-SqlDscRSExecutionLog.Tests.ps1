[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSExecutionLog' {
    Context 'When Get-SqlDscRSConfiguration fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }

            Mock -CommandName Invoke-SqlDscQuery
        }

        It 'Should pass the original exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0

            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }
    }

    BeforeDiscovery {
        $incompleteDatabaseSettings = @(
            @{ DatabaseServerName = ''; DatabaseName = 'ReportServer'; MissingProperty = 'DatabaseServerName' }
            @{ DatabaseServerName = 'localhost'; DatabaseName = ''; MissingProperty = 'DatabaseName' }
        )
    }

    Context 'When the configuration has no <MissingProperty>' -ForEach $incompleteDatabaseSettings {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return @{
                    DatabaseServerName = $DatabaseServerName
                    DatabaseName       = $DatabaseName
                }
            }

            Mock -CommandName Invoke-SqlDscQuery
        }

        It 'Should report incomplete database settings without querying the log' {
            $null = { Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSEL0002,Get-SqlDscRSExecutionLog'

            Should-NotInvoke -CommandName Invoke-SqlDscQuery
        }
    }

    Context 'When parameter validation' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSExecutionLog').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSExecutionLog'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-InstanceName] <string> [[-StartTime] <datetime>] [[-EndTime] <datetime>] [[-UserName] <string>] [[-ReportPath] <string>] [[-MaxRows] <int>] [[-Credential] <pscredential>] [[-LoginType] <string>] [[-StatementTimeout] <int>] [-Encrypt] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'Get-SqlDscRSExecutionLog').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-SqlDscRSExecutionLog'
                MockParameterName  = 'LoginType'
                MockExpectedValues = @('Integrated', 'WindowsUser', 'SqlLogin')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the range <MockMinimum> to <MockMaximum> for <MockParameterName>' -ForEach @(
            @{
                MockCommandName   = 'Get-SqlDscRSExecutionLog'
                MockParameterName = 'MaxRows'
                MockMinimum       = 0
                MockMaximum       = 2147483647
            }
        ) {
            $mockValidateRange = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateRangeAttribute] }

            $mockValidateRange.MinRange | Should-Be $MockMinimum
            $mockValidateRange.MaxRange | Should-Be $MockMaximum
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSExecutionLog').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Data.DataRow') -IgnoreOrder
        }
    }

    Context 'When querying the execution log successfully' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServer'
                }
            }

            # Create a mock DataSet with results
            $mockDataTable = [System.Data.DataTable]::new()
            $null = $mockDataTable.Columns.Add('InstanceName', [System.String])
            $null = $mockDataTable.Columns.Add('ItemPath', [System.String])
            $null = $mockDataTable.Columns.Add('UserName', [System.String])
            $null = $mockDataTable.Columns.Add('TimeStart', [System.DateTime])
            $null = $mockDataTable.Columns.Add('Status', [System.String])

            $mockRow = $mockDataTable.NewRow()
            $mockRow['InstanceName'] = 'SSRS'
            $mockRow['ItemPath'] = '/Sales/Revenue'
            $mockRow['UserName'] = 'DOMAIN\TestUser'
            $mockRow['TimeStart'] = [System.DateTime]::new(2025, 1, 1, 10, 0, 0)
            $mockRow['Status'] = 'rsSuccess'
            $mockDataTable.Rows.Add($mockRow)

            $mockDataSet = [System.Data.DataSet]::new()
            $mockDataSet.Tables.Add($mockDataTable)

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                return $mockDataSet
            }
        }

        It 'Should return execution log entries' {
            $result = Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force

            $result | Should-BeTruthy
            $result.ItemPath | Should-Be '/Sales/Revenue'
            $result.UserName | Should-Be 'DOMAIN\TestUser'

            Should-Invoke -CommandName Get-SqlDscRSConfiguration -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }

        It 'Should pass the default query parameters to Invoke-SqlDscQuery' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $ServerName -eq 'localhost' -and
                $InstanceName -eq 'MSSQLSERVER' -and
                $DatabaseName -eq 'ReportServer' -and
                $Query -match 'TOP \(1000\)' -and
                -not $PesterBoundParameters.ContainsKey('LoginType') -and
                $PassThru -eq $true -and
                $Force -eq $true
            } -Scope It -Times 1
        }
    }

    Context 'When the database server name contains a named instance' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'SqlServer01\RSDB'
                    DatabaseName       = 'ReportServer'
                }
            }

            $mockDataSet = [System.Data.DataSet]::new()
            $mockDataTable = [System.Data.DataTable]::new()
            $mockDataSet.Tables.Add($mockDataTable)

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                return $mockDataSet
            }
        }

        It 'Should parse the server and instance name correctly' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $ServerName -eq 'SqlServer01' -and
                $InstanceName -eq 'RSDB'
            } -Scope It -Times 1
        }
    }

    Context 'When using filter parameters' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServer'
                }
            }

            $mockDataSet = [System.Data.DataSet]::new()
            $mockDataTable = [System.Data.DataTable]::new()
            $mockDataSet.Tables.Add($mockDataTable)

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                return $mockDataSet
            }
        }

        It 'Should include StartTime filter in the query' {
            $startTime = [System.DateTime]::new(2025, 1, 1)

            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -StartTime $startTime -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -match "TimeStart >= '2025-01-01 00:00:00'"
            } -Scope It -Times 1
        }

        It 'Should include EndTime filter in the query' {
            $endTime = [System.DateTime]::new(2025, 12, 31, 23, 59, 59)

            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -EndTime $endTime -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -match "TimeStart <= '2025-12-31 23:59:59'"
            } -Scope It -Times 1
        }

        It 'Should include UserName filter in the query' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -UserName 'DOMAIN\%' -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -match "UserName LIKE 'DOMAIN\\%'"
            } -Scope It -Times 1
        }

        It 'Should include ReportPath filter in the query' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -ReportPath '/Sales/%' -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -match "ItemPath LIKE '/Sales/%'"
            } -Scope It -Times 1
        }

        It 'Should include MaxRows in the query' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -MaxRows 500 -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -match 'TOP \(500\)'
            } -Scope It -Times 1
        }

        It 'Should not include TOP clause when MaxRows is 0' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -MaxRows 0 -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Query -notmatch 'TOP'
            } -Scope It -Times 1
        }
    }

    Context 'When using credential parameters' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServer'
                }
            }

            $mockDataSet = [System.Data.DataSet]::new()
            $mockDataTable = [System.Data.DataTable]::new()
            $mockDataSet.Tables.Add($mockDataTable)

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                return $mockDataSet
            }
        }

        It 'Should pass Credential to Invoke-SqlDscQuery' {
            $securePassword = ConvertTo-SecureString -String 'TestPassword' -AsPlainText -Force
            $credential = [System.Management.Automation.PSCredential]::new('TestUser', $securePassword)

            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Credential $credential -LoginType 'SqlLogin' -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $null -ne $Credential -and
                $LoginType -eq 'SqlLogin'
            } -Scope It -Times 1
        }

        It 'Should pass Encrypt to Invoke-SqlDscQuery' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Encrypt -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $Encrypt -eq $true
            } -Scope It -Times 1
        }

        It 'Should pass StatementTimeout to Invoke-SqlDscQuery' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -StatementTimeout 120 -Force

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $StatementTimeout -eq 120
            } -Scope It -Times 1
        }
    }

    Context 'When the query fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServer'
                }
            }

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                throw 'Connection failed'
            }
        }

        It 'Should write an error and return null' {
            $mockResult = @(Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -Force -ErrorAction 'Continue' 2>&1 3>&1 4>&1 5>&1 6>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].FullyQualifiedErrorId | Should-Be 'GSRSEL0001,Get-SqlDscRSExecutionLog'
            $mockResult[0].Exception.GetBaseException().Message | Should-Be 'Connection failed'

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 1
        }
    }

    Context 'When querying Power BI Report Server' {
        # cSpell: ignore PBIRS
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'PBIRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServerPBIRS'
                }
            }

            $mockDataSet = [System.Data.DataSet]::new()
            $mockDataTable = [System.Data.DataTable]::new()
            $mockDataSet.Tables.Add($mockDataTable)

            Mock -CommandName Invoke-SqlDscQuery -MockWith {
                return $mockDataSet
            }
        }

        It 'Should query the correct database for PBIRS' {
            Get-SqlDscRSExecutionLog -InstanceName 'PBIRS' -Force

            Should-Invoke -CommandName Get-SqlDscRSConfiguration -Exactly -ParameterFilter {
                $InstanceName -eq 'PBIRS'
            } -Scope It -Times 1

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -ParameterFilter {
                $DatabaseName -eq 'ReportServerPBIRS'
            } -Scope It -Times 1
        }
    }

    Context 'When WhatIf is used' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
                return [PSCustomObject]@{
                    InstanceName       = 'SSRS'
                    DatabaseServerName = 'localhost'
                    DatabaseName       = 'ReportServer'
                }
            }

            Mock -CommandName Invoke-SqlDscQuery
        }

        It 'Should not execute the query' {
            Get-SqlDscRSExecutionLog -InstanceName 'SSRS' -WhatIf

            Should-Invoke -CommandName Invoke-SqlDscQuery -Exactly -Scope It -Times 0
        }
    }
}
