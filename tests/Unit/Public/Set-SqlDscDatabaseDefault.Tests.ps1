[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscDatabaseDefault' -Tag 'Public' {
    Context 'When the named database is missing on the first server' {
        BeforeAll {
            $mockServerWithoutObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerWithObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockObject = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerWithObject, 'Sales')
            $mockServerWithObject.Databases.Add($mockObject)
            $mockServers = @($mockServerWithoutObject, $mockServerWithObject)
            $expectedMessage = (InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }) -f 'Sales'
        }

        It 'Should stop the pipeline and let the default caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockServers | Set-SqlDscDatabaseDefault -Name 'Sales' -DefaultFileGroup 'Archive' -Force -PassThru
            }

            $result.Errors.Count | Should-Be 1
            ($result.Errors[0].FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeTrue
            $mockObject.SetDefaultFileGroupCalls | Should-Be 0
        }

        It 'Should let a guarded caller catch the missing database error' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                $mockServers | Set-SqlDscDatabaseDefault -Name 'Sales' -DefaultFileGroup 'Archive' -Force -PassThru -ErrorAction 'Stop'
            }

            ($result.Error.FullyQualifiedErrorId -split ',')[0] | Should-Be 'GSDD0001'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.TargetObject | Should-Be 'Sales'
            $result.Output.Count | Should-Be 0
            $result.Continued | Should-BeFalse
            $mockObject.SetDefaultFileGroupCalls | Should-Be 0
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
                Should-Throw -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When command is called' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObject'
                ExpectedParameters = '-ServerObject <Server> -Name <string> [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-Force] [-Refresh] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObject'
                ExpectedParameters = '-DatabaseObject <Database> [-DefaultFileGroup <string>] [-DefaultFileStreamFileGroup <string>] [-DefaultFullTextCatalog <string>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscDatabaseDefault').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have Name as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscDatabaseDefault').Parameters['Name']
            $parameterInfo.Attributes.Where({ $_.TypeId -eq [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'ServerObject' }).Mandatory | Should-BeTrue
        }

        It 'Should have ServerObject as a mandatory parameter in ServerObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscDatabaseDefault').Parameters['ServerObject']
            $parameterInfo.Attributes.Where({ $_.TypeId -eq [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'ServerObject' }).Mandatory | Should-BeTrue
        }

        It 'Should have DatabaseObject as a mandatory parameter in DatabaseObject parameter set' {
            $parameterInfo = (Get-Command -Name 'Set-SqlDscDatabaseDefault').Parameters['DatabaseObject']
            $parameterInfo.Attributes.Where({ $_.TypeId -eq [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'DatabaseObject' }).Mandatory | Should-BeTrue
        }

        It 'Should support ShouldProcess' {
            $commandInfo = Get-Command -Name 'Set-SqlDscDatabaseDefault'
            $commandInfo.Parameters['WhatIf'] | Should-BeTruthy
            $commandInfo.Parameters['Confirm'] | Should-BeTruthy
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
