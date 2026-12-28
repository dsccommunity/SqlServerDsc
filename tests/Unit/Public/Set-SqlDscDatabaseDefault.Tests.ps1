[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabaseDefault' -Tag 'Public' {
    Context 'When the lookup fails on the second server' {
        BeforeEach {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockSecondServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockThirdServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServers = @($mockFirstServer, $mockSecondServer, $mockThirdServer)

            $mockFirstDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Sales')
            $mockThirdDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockThirdServer, 'Sales')

            foreach ($mockDatabase in @($mockFirstDatabase, $mockThirdDatabase))
            {
                Add-Member -InputObject $mockDatabase -NotePropertyName MockWrites -NotePropertyValue 0
                Add-Member -InputObject $mockDatabase -MemberType ScriptMethod -Name SetDefaultFileGroup -Force -Value {
                    $this.MockWrites++
                }
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                if ($ServerObject -eq $mockSecondServer)
                {
                    throw 'Lookup failed'
                }

                if ($ServerObject -eq $mockFirstServer)
                {
                    return $mockFirstDatabase
                }

                return $mockThirdDatabase
            }
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @(
                $mockServers |
                    Set-SqlDscDatabaseDefault -Name 'Sales' -DefaultFileGroup 'Primary' -Force -PassThru -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'Lookup failed'
            $mockResult[2] | Should-BeSame $mockThirdDatabase
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 3 -Scope It
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockThirdDatabase.MockWrites | Should-Be 1
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $null = {
                $mockServers |
                    Set-SqlDscDatabaseDefault -Name 'Sales' -DefaultFileGroup 'Primary' -Force -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionMessage 'Lookup failed'

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstDatabase
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 2 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscDatabase -ParameterFilter { $ServerObject -eq $mockThirdServer }
            $mockFirstDatabase.MockWrites | Should-Be 1
            $mockThirdDatabase.MockWrites | Should-Be 0
        }
    }

    Context 'When Get-SqlDscDatabase fails' {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            Mock -CommandName Get-SqlDscDatabase -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Set-SqlDscDatabaseDefault -ServerObject $mockServer -Name 'Sales' -DefaultFileGroup 'Primary' -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When command is called' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'Set-SqlDscDatabaseDefault').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefault'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Set-SqlDscDatabaseDefault'
                MockParameterSetName   = 'DatabaseObject'
                MockExpectedParameters = '-DatabaseObject <Database> [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Set-SqlDscDatabaseDefault'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Set-SqlDscDatabaseDefault'
                MockParameterSetName           = 'DatabaseObject'
                MockExpectedPipelineParameters = @('DatabaseObject')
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscDatabaseDefault').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscDatabaseDefault').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When using parameter set ServerObject' {
        Context 'When database exists' {
            BeforeAll {
                Mock -CommandName Get-SqlDscDatabase -MockWith {
                    if ($Name -eq 'TestDatabase') {
                        $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                        return $mockDatabaseObject
                    }
                    else {
                        throw "Database '$Name' was not found."
                    }
                }
            }

            It 'Should set default filegroup when DefaultFileGroup parameter is specified' {
                InModuleScope -ScriptBlock {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                    # Mock the SetDefaultFileGroup method on the database object that will be returned
                    Mock -CommandName Get-SqlDscDatabase -MockWith {
                        $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileGroup' -Value {
                            param($fileGroupName)
                            $this.DefaultFileGroup = $fileGroupName
                        } -Force
                        return $mockDatabaseObject
                    }

                    $null = Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -DefaultFileGroup 'NewFileGroup' -Force

                    # Verify that Get-SqlDscDatabase was called
                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }

            It 'Should set default FILESTREAM filegroup when DefaultFileStreamFileGroup parameter is specified' {
                InModuleScope -ScriptBlock {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                    Mock -CommandName Get-SqlDscDatabase -MockWith {
                        $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileStreamFileGroup' -Value 'FileStreamGroup' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileStreamFileGroup' -Value {
                            param($fileGroupName)
                            $this.DefaultFileStreamFileGroup = $fileGroupName
                        } -Force
                        return $mockDatabaseObject
                    }

                    $null = Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -DefaultFileStreamFileGroup 'NewFileStreamGroup' -Force

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }

            It 'Should set default Full-Text catalog when DefaultFullTextCatalog parameter is specified' {
                InModuleScope -ScriptBlock {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                    Mock -CommandName Get-SqlDscDatabase -MockWith {
                        $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFullTextCatalog' -Value 'FTCatalog' -Force
                        $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFullTextCatalog' -Value {
                            param($catalogName)
                            $this.DefaultFullTextCatalog = $catalogName
                        } -Force
                        return $mockDatabaseObject
                    }

                    $null = Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -DefaultFullTextCatalog 'NewFTCatalog' -Force

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }

            It 'Should return database object when PassThru is specified' {
                InModuleScope -ScriptBlock {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                    $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                    $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                    $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force
                    $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileGroup' -Value {
                        param($fileGroupName)
                        $this.DefaultFileGroup = $fileGroupName
                    } -Force

                    Mock -CommandName Get-SqlDscDatabase -MockWith { return $mockDatabaseObject }

                    $result = Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -DefaultFileGroup 'PassThruTest' -PassThru -Force
                    $result | Should-Be $mockDatabaseObject
                    $result.DefaultFileGroup | Should-Be 'PassThruTest'

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When database does not exist' {
            It 'Should throw an exception when database is not found' {
                InModuleScope -ScriptBlock {
                    $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force

                    # Mock Get-SqlDscDatabase to throw the same error it would throw when a database is not found
                    Mock -CommandName Get-SqlDscDatabase -MockWith {
                        if ($ErrorAction -eq 'Stop') {
                            $missingDatabaseMessage = "Database '$Name' was not found."
                            $writeErrorParameters = @{
                                Message      = $missingDatabaseMessage
                                Category     = 'ObjectNotFound'
                                ErrorId      = 'GSDD0001'
                                TargetObject = $Name
                            }
                            Write-Error @writeErrorParameters -ErrorAction 'Stop'
                        }
                    }

                    $null = { Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'NonExistentDatabase' -DefaultFileGroup 'TestGroup' -Force } | Should-Throw -ExceptionMessage "*Database 'NonExistentDatabase' on instance 'TestInstance'*"

                    Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When using parameter set DatabaseObject' {
        It 'Should set default filegroup when DefaultFileGroup parameter is specified' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileGroup' -Value {
                    param($fileGroupName)
                    $this.DefaultFileGroup = $fileGroupName
                } -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                    $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                    return $mockParent
                } -Force

                $null = Set-SqlDscDatabaseDefault -DatabaseObject $mockDatabaseObject -DefaultFileGroup 'DirectFileGroup' -Force
                $mockDatabaseObject.DefaultFileGroup | Should-Be 'DirectFileGroup'
            }
        }

        It 'Should set default FILESTREAM filegroup when DefaultFileStreamFileGroup parameter is specified' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileStreamFileGroup' -Value 'FileStreamGroup' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileStreamFileGroup' -Value {
                    param($fileGroupName)
                    $this.DefaultFileStreamFileGroup = $fileGroupName
                } -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                    $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                    return $mockParent
                } -Force

                $null = Set-SqlDscDatabaseDefault -DatabaseObject $mockDatabaseObject -DefaultFileStreamFileGroup 'DirectStreamGroup' -Force
                $mockDatabaseObject.DefaultFileStreamFileGroup | Should-Be 'DirectStreamGroup'
            }
        }

        It 'Should set default Full-Text catalog when DefaultFullTextCatalog parameter is specified' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFullTextCatalog' -Value 'FTCatalog' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFullTextCatalog' -Value {
                    param($catalogName)
                    $this.DefaultFullTextCatalog = $catalogName
                } -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                    $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                    return $mockParent
                } -Force

                $null = Set-SqlDscDatabaseDefault -DatabaseObject $mockDatabaseObject -DefaultFullTextCatalog 'DirectFTCatalog' -Force
                $mockDatabaseObject.DefaultFullTextCatalog | Should-Be 'DirectFTCatalog'
            }
        }

        It 'Should return database object when PassThru is specified' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileGroup' -Value {
                    param($fileGroupName)
                    $this.DefaultFileGroup = $fileGroupName
                } -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'Parent' -Value {
                    $mockParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                    $mockParent | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                    return $mockParent
                } -Force

                $result = Set-SqlDscDatabaseDefault -DatabaseObject $mockDatabaseObject -DefaultFileGroup 'PassThruDirect' -PassThru -Force
                $result | Should-Be $mockDatabaseObject
                $result.DefaultFileGroup | Should-Be 'PassThruDirect'
            }
        }
    }

    Context 'When using ShouldProcess' {
        It 'Should not modify database when WhatIf is specified' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force
                $mockDatabaseObject | Add-Member -MemberType 'ScriptMethod' -Name 'SetDefaultFileGroup' -Value {
                    param($fileGroupName)
                    $this.DefaultFileGroup = $fileGroupName
                } -Force

                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'TestDatabase' = $mockDatabaseObject
                    }
                } -Force

                $originalDefaultFileGroup = $mockDatabaseObject.DefaultFileGroup

                Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -DefaultFileGroup 'WhatIfTest' -WhatIf

                $mockDatabaseObject.DefaultFileGroup | Should-Be $originalDefaultFileGroup
            }
        }
    }

    Context 'When no parameters that change defaults are specified' {
        It 'Should not call any SetDefault methods' {
            InModuleScope -ScriptBlock {
                $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
                $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFileGroup' -Value 'PRIMARY' -Force

                $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
                $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
                $mockServerObject | Add-Member -MemberType 'ScriptProperty' -Name 'Databases' -Value {
                    return @{
                        'TestDatabase' = $mockDatabaseObject
                    }
                } -Force

                $originalDefaultFileGroup = $mockDatabaseObject.DefaultFileGroup

                Set-SqlDscDatabaseDefault -ServerObject $mockServerObject -Name 'TestDatabase' -Force

                $mockDatabaseObject.DefaultFileGroup | Should-Be $originalDefaultFileGroup
            }
        }
    }
}
