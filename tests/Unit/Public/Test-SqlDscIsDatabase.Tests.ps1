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
            $result = Test-SqlDscIsDatabase -ServerObject $mockServer -Name 'Sales' -ErrorAction 'SilentlyContinue' -ErrorVariable lookupErrors

            $result | Should-BeFalse
            $lookupErrors[-1].Exception.Message | Should-Be 'Lookup failed'
        }
    }

    Context 'When Refresh fails for a database with a cached entry' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales'))
            $mockNextServer.Databases.Add([Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Sales'))
            $mockServers = @($mockServer, $mockNextServer)

            Add-Member -InputObject $mockServer.Databases -MemberType ScriptMethod -Name Refresh -Force -Value {
                throw [System.InvalidOperationException]::new('Refresh failed')
            }
        }

        It 'Should report the failure with false and continue with the next server by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Test-SqlDscIsDatabase -Name 'Sales' -Refresh
            }

            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 2
            $result.Output[0] | Should-BeFalse
            $result.Output[1] | Should-BeTrue
            $result.Continued | Should-BeTrue
        }

        It 'Should let a guarded caller catch the refresh failure before a Boolean is returned' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Test-SqlDscIsDatabase -Name 'Sales' -Refresh -ErrorAction 'Stop'
            }

            $result.Error.Exception.GetBaseException().Message | Should-Be 'Refresh failed'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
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

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set __AllParameterSets' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [-Name] <String> [-Refresh] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Test-SqlDscIsDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsDatabase').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsDatabase').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Refresh as an optional parameter' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsDatabase').Parameters['Refresh']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have ServerObject accept pipeline input' {
            $parameterInfo = (Get-Command -Name 'Test-SqlDscIsDatabase').Parameters['ServerObject']
            $parameterInfo.Attributes.ValueFromPipeline | Should-All -FilterScript { $_ | Should-BeTrue }
        }
    }
}
