[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscIsDatabase' -Tag 'Public' {
    Context 'When Get-SqlDscDatabase fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should report the lookup failure and return false' {
            $mockResult = @(Test-SqlDscIsDatabase -ServerObject $mockServer -Name 'Sales' -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'Lookup failed'
            $mockResult[1] | Should-BeFalse
        }
    }

    Context 'When Refresh fails for a database with a cached entry' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales'))
            $mockFirstServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales'))
            $mockNextServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales'))
            $mockServers = @($mockFirstServer, $mockServer, $mockNextServer)

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @($mockServers | Test-SqlDscIsDatabase -Name 'Sales' -Refresh -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 4
            $mockResult[0] | Should-BeTrue
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult[2] | Should-BeFalse
            $mockResult[3] | Should-BeTrue
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                $mockServers | Test-SqlDscIsDatabase -Name 'Sales' -Refresh -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw

            $mockError.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeTrue
        }
    }

    Context 'When Refresh succeeds and the database is absent' {
        It 'Should return false without reporting an error to a guarded caller' {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()

            $result = Test-SqlDscIsDatabase -ServerObject $mockServer -Name 'Sales' -Refresh -ErrorAction 'Stop'

            $result | Should-BeFalse
        }
    }

    Context 'When testing if database exists' {
        BeforeAll {
            $mockExistingDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockExistingDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force

            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
        }

        It 'Should return true when database exists' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockExistingDatabase
            }

            $result = Test-SqlDscIsDatabase -ServerObject $mockServerObject -Name 'TestDatabase'

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and $Name -eq 'TestDatabase' -and $Refresh -eq $false
            } -Scope It -Times 1
        }

        It 'Should return false when database does not exist' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $null
            }

            $result = Test-SqlDscIsDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase'

            $result | Should-BeFalse

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and $Name -eq 'NonExistentDatabase' -and $Refresh -eq $false
            } -Scope It -Times 1
        }

        It 'Should call Refresh when Refresh parameter is specified' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockExistingDatabase
            }

            $result = Test-SqlDscIsDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and $Name -eq 'TestDatabase' -and $Refresh -eq $true
            } -Scope It -Times 1
        }

        It 'Should support pipeline input' {
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockExistingDatabase
            }

            $result = $mockServerObject | Test-SqlDscIsDatabase -Name 'TestDatabase'

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -ParameterFilter {
                $ServerObject -eq $mockServerObject -and $Name -eq 'TestDatabase' -and $Refresh -eq $false
            } -Scope It -Times 1
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Test-SqlDscIsDatabase').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Test-SqlDscIsDatabase'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-ServerObject] <Server> [-Name] <String> [-Refresh] [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Test-SqlDscIsDatabase'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscIsDatabase').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
        }
    }
}
