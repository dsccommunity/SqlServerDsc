[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscFileGroup' -Tag 'Public' {
    Context 'When converting the filegroup specification fails' {
        BeforeAll {
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            $mockDatabase.Parent = [Microsoft.SqlServer.Management.Smo.Server]::CreateTypeInstance()
            $mockSpec = InModuleScope -ScriptBlock {
                return [DatabaseFileGroupSpec]::new('Archive')
            }

            Mock -CommandName ConvertTo-SqlDscFileGroup -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { New-SqlDscFileGroup -Database $mockDatabase -FileGroupSpec $mockSpec -Force } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When creating a new FileGroup with a Database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject.Name = 'TestDatabase'
            $mockDatabaseObject.Parent = $mockServerObject
        }

        It 'Should create a FileGroup successfully' {
            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -Name 'MyFileGroup' -Confirm:$false

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'MyFileGroup'
            $result.Parent | Should-Be $mockDatabaseObject
        }

        It 'Should create a PRIMARY FileGroup successfully' {
            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -Name 'PRIMARY' -Confirm:$false

            $result | Should-BeTruthy
            $result.Name | Should-Be 'PRIMARY'
            $result.Parent | Should-Be $mockDatabaseObject
        }

        It 'Should support Force parameter to bypass confirmation' {
            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -Name 'ForcedFileGroup' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'ForcedFileGroup'
            $result.Parent | Should-Be $mockDatabaseObject
        }

        It 'Should throw terminating error when Database object has no Parent property set' {
            $mockDatabaseWithoutParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseWithoutParent.Name = 'TestDatabaseNoParent'

            $null = { New-SqlDscFileGroup -Database $mockDatabaseWithoutParent -Name 'InvalidFileGroup' -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*must have a Server object attached to the Parent property*' -FullyQualifiedErrorId 'NSDFG0003,New-SqlDscFileGroup'
        }

        It 'Should return null when WhatIf is specified' {
            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -Name 'WhatIfFileGroup' -WhatIf

            $result | Should-BeFalsy
        }
    }

    Context 'When creating a standalone FileGroup' {
        It 'Should create a standalone FileGroup without a Database' {
            $result = New-SqlDscFileGroup -Name 'StandaloneFileGroup'

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'StandaloneFileGroup'
            $result.Parent | Should-BeFalsy
        }

        It 'Should create a standalone PRIMARY FileGroup' {
            $result = New-SqlDscFileGroup -Name 'PRIMARY'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'PRIMARY'
            $result.Parent | Should-BeFalsy
        }
    }

    Context 'When creating a FileGroup specification using AsSpec' {
        It 'Should create a DatabaseFileGroupSpec object' {
            InModuleScope -ScriptBlock {
                $result = New-SqlDscFileGroup -Name 'MyFileGroup' -AsSpec

                $result | Should-BeTruthy
                $result.GetType().Name | Should-Be 'DatabaseFileGroupSpec'
                $result.Name | Should-Be 'MyFileGroup'
                $result.Files | Should-BeFalsy
                $result.ReadOnly | Should-BeFalse
                $result.IsDefault | Should-BeFalse
            }
        }

        It 'Should create a DatabaseFileGroupSpec with ReadOnly property set' {
            InModuleScope -ScriptBlock {
                $result = New-SqlDscFileGroup -Name 'ReadOnlyFileGroup' -AsSpec -ReadOnly

                $result | Should-BeTruthy
                $result.GetType().Name | Should-Be 'DatabaseFileGroupSpec'
                $result.Name | Should-Be 'ReadOnlyFileGroup'
                $result.ReadOnly | Should-BeTrue
                $result.IsDefault | Should-BeFalse
            }
        }

        It 'Should create a DatabaseFileGroupSpec with IsDefault property set' {
            InModuleScope -ScriptBlock {
                $result = New-SqlDscFileGroup -Name 'PRIMARY' -AsSpec -IsDefault

                $result | Should-BeTruthy
                $result.GetType().Name | Should-Be 'DatabaseFileGroupSpec'
                $result.Name | Should-Be 'PRIMARY'
                $result.IsDefault | Should-BeTrue
                $result.ReadOnly | Should-BeFalse
            }
        }

        It 'Should create a DatabaseFileGroupSpec with Files property set' {
            InModuleScope -ScriptBlock {
                # Create mock DatabaseFileSpec objects
                $mockFileSpec1 = [DatabaseFileSpec]::new()
                $mockFileSpec1.Name = 'TestFile1'
                $mockFileSpec1.FileName = 'C:\SQLData\TestFile1.ndf'

                $mockFileSpec2 = [DatabaseFileSpec]::new()
                $mockFileSpec2.Name = 'TestFile2'
                $mockFileSpec2.FileName = 'C:\SQLData\TestFile2.ndf'

                $result = New-SqlDscFileGroup -Name 'DataFileGroup' -AsSpec -Files @($mockFileSpec1, $mockFileSpec2)

                $result | Should-BeTruthy
                $result.GetType().Name | Should-Be 'DatabaseFileGroupSpec'
                $result.Name | Should-Be 'DataFileGroup'
                $result.Files | Should-BeCollection -Count 2
                $result.Files[0].Name | Should-Be 'TestFile1'
                $result.Files[1].Name | Should-Be 'TestFile2'
            }
        }

        It 'Should create a DatabaseFileGroupSpec with all properties set' {
            InModuleScope -ScriptBlock {
                $mockFileSpec = [DatabaseFileSpec]::new()
                $mockFileSpec.Name = 'PrimaryFile'
                $mockFileSpec.FileName = 'C:\SQLData\PrimaryFile.mdf'

                $result = New-SqlDscFileGroup -Name 'PRIMARY' -AsSpec -Files @($mockFileSpec) -IsDefault -ReadOnly

                $result | Should-BeTruthy
                $result.GetType().Name | Should-Be 'DatabaseFileGroupSpec'
                $result.Name | Should-Be 'PRIMARY'
                $result.Files | Should-BeCollection -Count 1
                $result.IsDefault | Should-BeTrue
                $result.ReadOnly | Should-BeTrue
            }
        }
    }

    Context 'When creating a FileGroup from a FileGroupSpec with Database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject.InstanceName = 'TestInstance'

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject.Name = 'TestDatabase'
            $mockDatabaseObject.Parent = $mockServerObject

            # Mock ConvertTo-SqlDscFileGroup
            Mock -CommandName ConvertTo-SqlDscFileGroup -MockWith {
                $fileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList $DatabaseObject, $FileGroupSpec.Name
                $fileGroup.ReadOnly = $FileGroupSpec.ReadOnly
                $fileGroup.IsDefault = $FileGroupSpec.IsDefault
                return $fileGroup
            }
        }

        It 'Should create a FileGroup from a FileGroupSpec object' {
            $mockFileGroupSpec = InModuleScope -ScriptBlock {
                $spec = [DatabaseFileGroupSpec]::new()
                $spec.Name = 'SpecFileGroup'
                $spec.ReadOnly = $false
                $spec.IsDefault = $false
                return $spec
            }

            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -FileGroupSpec $mockFileGroupSpec -Confirm:$false

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'SpecFileGroup'
            $result.Parent | Should-Be $mockDatabaseObject

            Should-Invoke -CommandName ConvertTo-SqlDscFileGroup -Exactly -ParameterFilter {
                $DatabaseObject -eq $mockDatabaseObject -and $FileGroupSpec.Name -eq 'SpecFileGroup'
            } -Scope It -Times 1
        }

        It 'Should create a FileGroup from a FileGroupSpec with properties set' {
            $mockFileGroupSpec = InModuleScope -ScriptBlock {
                $spec = [DatabaseFileGroupSpec]::new()
                $spec.Name = 'ReadOnlySpec'
                $spec.ReadOnly = $true
                $spec.IsDefault = $false
                return $spec
            }

            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -FileGroupSpec $mockFileGroupSpec -Force

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'ReadOnlySpec'
            $result.ReadOnly | Should-BeTrue

            Should-Invoke -CommandName ConvertTo-SqlDscFileGroup -Exactly -ParameterFilter {
                $DatabaseObject -eq $mockDatabaseObject -and $FileGroupSpec.ReadOnly -eq $true
            } -Scope It -Times 1
        }

        It 'Should throw terminating error when Database object has no Parent property set' {
            $mockDatabaseWithoutParent = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseWithoutParent.Name = 'TestDatabaseNoParent'

            $mockFileGroupSpec = InModuleScope -ScriptBlock {
                $spec = [DatabaseFileGroupSpec]::new()
                $spec.Name = 'FailFileGroup'
                return $spec
            }

            $null = { New-SqlDscFileGroup -Database $mockDatabaseWithoutParent -FileGroupSpec $mockFileGroupSpec -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage '*must have a Server object attached to the Parent property*' -FullyQualifiedErrorId 'NSDFG0003,New-SqlDscFileGroup'
        }

        It 'Should return null when WhatIf is specified' {
            $mockFileGroupSpec = InModuleScope -ScriptBlock {
                $spec = [DatabaseFileGroupSpec]::new()
                $spec.Name = 'WhatIfSpec'
                return $spec
            }

            $result = New-SqlDscFileGroup -Database $mockDatabaseObject -FileGroupSpec $mockFileGroupSpec -WhatIf

            $result | Should-BeFalsy
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly four parameter sets' {
            (Get-Command -Name 'New-SqlDscFileGroup').ParameterSets.Count | Should-Be 4
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscFileGroup'
                MockParameterSetName   = 'WithDatabase'
                MockExpectedParameters = '-Database <Database> -Name <string> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscFileGroup'
                MockParameterSetName   = 'WithDatabaseFromSpec'
                MockExpectedParameters = '-Database <Database> -FileGroupSpec <DatabaseFileGroupSpec> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscFileGroup'
                MockParameterSetName   = 'AsSpec'
                MockExpectedParameters = '-Name <string> -AsSpec [-Files <DatabaseFileSpec[]>] [-ReadOnly] [-IsDefault] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscFileGroup'
                MockParameterSetName   = 'Standalone'
                MockExpectedParameters = '-Name <string> [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use Standalone as the default parameter set' {
            (Get-Command -Name 'New-SqlDscFileGroup').DefaultParameterSet | Should-Be 'Standalone'
        }

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscFileGroup').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscFileGroup').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.FileGroup', 'DatabaseFileGroupSpec')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
