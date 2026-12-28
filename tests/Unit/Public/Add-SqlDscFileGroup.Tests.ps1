<#
    .SYNOPSIS
        Unit tests for Add-SqlDscFileGroup.

    .DESCRIPTION
        Unit tests for Add-SqlDscFileGroup.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Add-SqlDscFileGroup' -Tag 'Public' {
    Context 'When adding FileGroups to a Database' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'MyDatabase')
            $mockFileGroupObject1 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject, 'FG1')
            $mockFileGroupObject2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject, 'FG2')
        }

        It 'Should add a single FileGroup to the Database without returning output' {
            $null = Add-SqlDscFileGroup -Database $mockDatabaseObject -FileGroup $mockFileGroupObject1

            $mockDatabaseObject.FileGroups.Count | Should-Be 1
            $mockDatabaseObject.FileGroups[0].Name | Should-Be 'FG1'
        }

        It 'Should add a FileGroup and return it when PassThru is specified' {
            $mockDatabaseObject2 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'MyDatabase2')
            $mockFileGroupObject3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject2, 'FG3')

            $result = Add-SqlDscFileGroup -Database $mockDatabaseObject2 -FileGroup $mockFileGroupObject3 -PassThru

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'FG3'
            $mockDatabaseObject2.FileGroups.Count | Should-Be 1
        }

        It 'Should add multiple FileGroups from an array' {
            $mockDatabaseObject3 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'MyDatabase3')
            $mockFileGroupObject4 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject3, 'FG4')
            $mockFileGroupObject5 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject3, 'FG5')
            $fileGroupArray = @($mockFileGroupObject4, $mockFileGroupObject5)

            $null = Add-SqlDscFileGroup -Database $mockDatabaseObject3 -FileGroup $fileGroupArray

            $mockDatabaseObject3.FileGroups.Count | Should-Be 2
            $mockDatabaseObject3.FileGroups[0].Name | Should-Be 'FG4'
            $mockDatabaseObject3.FileGroups[1].Name | Should-Be 'FG5'
        }

        It 'Should accept FileGroups from pipeline' {
            $mockDatabaseObject4 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'MyDatabase4')
            $mockFileGroupObject6 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject4, 'FG6')
            $mockFileGroupObject7 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject4, 'FG7')

            $null = @($mockFileGroupObject6, $mockFileGroupObject7) | Add-SqlDscFileGroup -Database $mockDatabaseObject4

            $mockDatabaseObject4.FileGroups.Count | Should-Be 2
            $mockDatabaseObject4.FileGroups[0].Name | Should-Be 'FG6'
            $mockDatabaseObject4.FileGroups[1].Name | Should-Be 'FG7'
        }

        It 'Should accept FileGroups from pipeline with PassThru' {
            $mockDatabaseObject5 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database' -ArgumentList @($mockServerObject, 'MyDatabase5')
            $mockFileGroupObject8 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject5, 'FG8')
            $mockFileGroupObject9 = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList @($mockDatabaseObject5, 'FG9')

            $result = @($mockFileGroupObject8, $mockFileGroupObject9) | Add-SqlDscFileGroup -Database $mockDatabaseObject5 -PassThru

            $result | Should-BeTruthy
            $result.Count | Should-Be 2
            $result[0].Name | Should-Be 'FG8'
            $result[1].Name | Should-Be 'FG9'
            $mockDatabaseObject5.FileGroups.Count | Should-Be 2
        }
    }

    Context 'When a file group cannot be added' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Sales')
            $mockFirstGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'FirstGroup')
            $mockSecondGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'SecondGroup')
            $mockThirdGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'ThirdGroup')

            Add-Member -InputObject $mockDatabase.FileGroups -NotePropertyName AddCalls -NotePropertyValue 0
            Add-Member -InputObject $mockDatabase.FileGroups -MemberType ScriptMethod -Name Add -Force -Value {
                param ($fileGroup)

                $this.AddCalls++

                if ($this.AddCalls -eq 2)
                {
                    throw [System.InvalidOperationException]::new('File group addition failed')
                }

                $this.Insert($this.Count, $fileGroup)
            }
        }

        It 'Should add and return only the first and third file groups from the pipeline with ErrorAction Continue' {
            $mockResult = @(
                @($mockFirstGroup, $mockSecondGroup, $mockThirdGroup) |
                    Add-SqlDscFileGroup -Database $mockDatabase -PassThru -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstGroup
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'File group addition failed'
            $mockResult[2] | Should-BeSame $mockThirdGroup
            $mockDatabase.FileGroups.AddCalls | Should-Be 3
            $mockDatabase.FileGroups.Count | Should-Be 2
            $mockDatabase.FileGroups[0] | Should-BeSame $mockFirstGroup
            $mockDatabase.FileGroups[1] | Should-BeSame $mockThirdGroup
        }

        It 'Should add and return only the first and third file groups from an array with ErrorAction Continue' {
            $mockParameters = @{
                Database  = $mockDatabase
                FileGroup = @($mockFirstGroup, $mockSecondGroup, $mockThirdGroup)
                PassThru  = $true
            }

            $mockResult = @(Add-SqlDscFileGroup @mockParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstGroup
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.GetBaseException().Message | Should-Be 'File group addition failed'
            $mockResult[2] | Should-BeSame $mockThirdGroup
            $mockDatabase.FileGroups.AddCalls | Should-Be 3
            $mockDatabase.FileGroups.Count | Should-Be 2
            $mockDatabase.FileGroups[0] | Should-BeSame $mockFirstGroup
            $mockDatabase.FileGroups[1] | Should-BeSame $mockThirdGroup
        }

        It 'Should keep only the first file group and skip the third with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                @($mockFirstGroup, $mockSecondGroup, $mockThirdGroup) |
                    Add-SqlDscFileGroup -Database $mockDatabase -PassThru -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'File group addition failed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstGroup
            $mockDatabase.FileGroups.AddCalls | Should-Be 2
            $mockDatabase.FileGroups.Count | Should-Be 1
            $mockDatabase.FileGroups[0] | Should-BeSame $mockFirstGroup
        }

        It 'Should skip addition and PassThru output with WhatIf' {
            $mockResult = @(Add-SqlDscFileGroup -Database $mockDatabase -FileGroup $mockFirstGroup -PassThru -WhatIf)

            $mockResult.Count | Should-Be 0
            $mockDatabase.FileGroups.AddCalls | Should-Be 0
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Add-SqlDscFileGroup').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Add-SqlDscFileGroup'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Database] <Database> [-FileGroup] <FileGroup[]> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Add-SqlDscFileGroup'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('FileGroup')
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
            $mockCmdletBinding = (Get-Command -Name 'Add-SqlDscFileGroup').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Add-SqlDscFileGroup').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.FileGroup[]')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
