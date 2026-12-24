[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'New-SqlDscDataFile' -Tag 'Public' {
    Context 'When converting the file specification fails' {
        BeforeAll {
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            $mockGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'PRIMARY')
            $mockSpec = InModuleScope -ScriptBlock {
                return [DatabaseFileSpec]::new('Sales', 'C:\Data\Sales.mdf')
            }

            Mock -CommandName ConvertTo-SqlDscDataFile -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should leave the file collection unchanged' {
            $null = { New-SqlDscDataFile -FileGroup $mockGroup -DataFileSpec $mockSpec -Force } |
                Should-Throw -ExceptionMessage 'Lookup failed'

            $mockGroup.Files.Count | Should-Be 0
        }
    }

    Context 'When adding a file to the filegroup fails' {
        BeforeAll {
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $mockDatabase.Name = 'Sales'
            $mockGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'PRIMARY')
            Add-Member -InputObject $mockGroup.Files -NotePropertyName AddCalls -NotePropertyValue 0
            Add-Member -InputObject $mockGroup.Files -MemberType ScriptMethod -Name Add -Force -Value {
                $this.AddCalls++
                throw [System.InvalidOperationException]::new('Data file addition failed')
            }
        }

        It 'Should report the failure without returning a data file' {
            $parameters = @{
                FileGroup = $mockGroup
                Name      = 'Sales'
                FileName  = 'C:\Data\Sales.mdf'
                PassThru  = $true
                Force     = $true
            }
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                New-SqlDscDataFile @parameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])

            $mockError.Exception.GetBaseException().Message | Should-Be 'Data file addition failed'
            $mockResult.Count | Should-Be 0
            $mockGroup.Files.AddCalls | Should-Be 1
            $mockGroup.Files.Count | Should-Be 0
        }
    }

    Context 'When creating a new DataFile' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject.Name = 'TestDatabase'

            $mockFileGroupObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList $mockDatabaseObject, 'PRIMARY'
        }

        It 'Should create a DataFile and add it to the FileGroup' {
            $initialFileCount = $mockFileGroupObject.Files.Count

            $null = New-SqlDscDataFile -FileGroup $mockFileGroupObject -Name 'MyDataFile' -FileName 'C:\Data\MyDataFile.mdf' -Confirm:$false

            $mockFileGroupObject.Files.Count | Should-Be ($initialFileCount + 1)
            $addedFile = $mockFileGroupObject.Files | Where-Object -FilterScript { $_.Name -eq 'MyDataFile' }
            $addedFile | Should-BeTruthy
            $addedFile.FileName | Should-Be 'C:\Data\MyDataFile.mdf'
        }

        It 'Should return the created DataFile when PassThru is specified' {
            $parameters = @{
                FileGroup = $mockFileGroupObject
                Name      = 'PassThruDataFile'
                FileName  = 'C:\Data\PassThruDataFile.mdf'
                PassThru  = $true
                Confirm   = $false
            }
            $result = @(New-SqlDscDataFile @parameters)

            $result.Count | Should-Be 1
            $result[0] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.DataFile'
            $result[0].Name | Should-Be 'PassThruDataFile'
            $result[0].FileName | Should-Be 'C:\Data\PassThruDataFile.mdf'
            $result[0].Parent | Should-Be $mockFileGroupObject
            $result[0] | Should-BeSame $mockFileGroupObject.Files['PassThruDataFile']
        }

        It 'Should not return anything when PassThru is not specified' {
            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -Name 'NoPassThruDataFile' -FileName 'C:\Data\NoPassThruDataFile.mdf' -Confirm:$false

            $result | Should-BeFalsy
        }

        It 'Should create a sparse file for database snapshot' {
            $initialFileCount = $mockFileGroupObject.Files.Count

            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -Name 'MySnapshot_Data' -FileName 'C:\Snapshots\MySnapshot_Data.ss' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.Name | Should-Be 'MySnapshot_Data'
            $result.FileName | Should-Be 'C:\Snapshots\MySnapshot_Data.ss'
            $result.Parent | Should-Be $mockFileGroupObject
            $mockFileGroupObject.Files.Count | Should-Be ($initialFileCount + 1)
        }

        It 'Should support Force parameter to bypass confirmation' {
            $initialFileCount = $mockFileGroupObject.Files.Count

            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -Name 'ForcedDataFile' -FileName 'C:\Data\ForcedDataFile.mdf' -PassThru -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'ForcedDataFile'
            $result.FileName | Should-Be 'C:\Data\ForcedDataFile.mdf'
            $result.Parent | Should-Be $mockFileGroupObject
            $mockFileGroupObject.Files.Count | Should-Be ($initialFileCount + 1)
        }

        It 'Should not add file when WhatIf is specified' {
            $initialFileCount = $mockFileGroupObject.Files.Count

            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -Name 'WhatIfDataFile' -FileName 'C:\Data\WhatIfDataFile.mdf' -WhatIf

            $result | Should-BeFalsy
            $mockFileGroupObject.Files.Count | Should-Be $initialFileCount
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'New-SqlDscDataFile').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscDataFile'
                MockParameterSetName   = 'Standard'
                MockExpectedParameters = '-FileGroup <FileGroup> -Name <string> -FileName <string> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscDataFile'
                MockParameterSetName   = 'FromSpec'
                MockExpectedParameters = '-FileGroup <FileGroup> -DataFileSpec <DatabaseFileSpec> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscDataFile'
                MockParameterSetName   = 'AsSpec'
                MockExpectedParameters = '-Name <string> -FileName <string> -AsSpec [-Size <double>] [-MaxSize <double>] [-Growth <double>] [-GrowthType <string>] [-IsPrimaryFile] [-WhatIf] [-Confirm] [<CommonParameters>]'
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

        It 'Should use Standard as the default parameter set' {
            (Get-Command -Name 'New-SqlDscDataFile').DefaultParameterSet | Should-Be 'Standard'
        }

        It 'Should have ConfirmImpact set to High' {
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscDataFile').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'New-SqlDscDataFile'
                MockParameterName  = 'GrowthType'
                MockExpectedValues = @('KB', 'MB', 'Percent')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscDataFile').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.DataFile', 'DatabaseFileSpec')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }

        It 'Should have ValidateNotNull attribute on DataFileSpec parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['DataFileSpec']
            $validateNotNullAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateNotNullAttribute] }
            $validateNotNullAttribute | Should-BeTruthy
        }
    }

    Context 'When creating a DataFile with AsSpec parameter set' {
        It 'Should return a DatabaseFileSpec object' {
            $result = New-SqlDscDataFile -Name 'MyDB_Primary' -FileName 'D:\SQLData\MyDB.mdf' -AsSpec

            $result | Should-BeTruthy
            $result.GetType().Name | Should-Be 'DatabaseFileSpec'
            $result.Name | Should-Be 'MyDB_Primary'
            $result.FileName | Should-Be 'D:\SQLData\MyDB.mdf'
        }

        It 'Should set IsPrimaryFile when specified' {
            $result = New-SqlDscDataFile -Name 'MyDB_Primary' -FileName 'D:\SQLData\MyDB.mdf' -IsPrimaryFile -AsSpec

            $result | Should-BeTruthy
            $result.IsPrimaryFile | Should-BeTrue
        }

        It 'Should set Size, MaxSize, Growth, and GrowthType when specified' {
            $result = New-SqlDscDataFile -Name 'MyDB_Primary' -FileName 'D:\SQLData\MyDB.mdf' -Size 102400 -MaxSize 5242880 -Growth 10240 -GrowthType 'KB' -AsSpec

            $result | Should-BeTruthy
            $result.Size | Should-Be 102400
            $result.MaxSize | Should-Be 5242880
            $result.Growth | Should-Be 10240
            $result.GrowthType | Should-Be 'KB'
        }
    }

    Context 'When creating a DataFile from a DatabaseFileSpec' {
        BeforeAll {
            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject.Name = 'TestDatabase'
        }

        It 'Should create a DataFile from a DatabaseFileSpec in the PRIMARY filegroup' {
            $mockFileGroupObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList $mockDatabaseObject, 'PRIMARY'

            $fileSpec = New-SqlDscDataFile -Name 'MyDB_Primary' -FileName 'D:\SQLData\MyDB.mdf' -IsPrimaryFile -AsSpec

            $initialFileCount = $mockFileGroupObject.Files.Count

            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -DataFileSpec $fileSpec -PassThru -Force

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockFileGroupObject.Files.Count | Should-Be ($initialFileCount + 1)
        }

        It 'Should throw an error when IsPrimaryFile is specified but filegroup is not PRIMARY' {
            $mockFileGroupObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList $mockDatabaseObject, 'SECONDARY'

            $fileSpec = New-SqlDscDataFile -Name 'MyDB_Primary' -FileName 'D:\SQLData\MyDB.mdf' -IsPrimaryFile -AsSpec

            $null = { New-SqlDscDataFile -FileGroup $mockFileGroupObject -DataFileSpec $fileSpec -Force -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*The primary file must reside in the PRIMARY filegroup*'
        }

        It 'Should create a DataFile from a DatabaseFileSpec without IsPrimaryFile in a non-PRIMARY filegroup' {
            $mockFileGroupObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup' -ArgumentList $mockDatabaseObject, 'SECONDARY'

            $fileSpec = New-SqlDscDataFile -Name 'MyDB_Secondary' -FileName 'D:\SQLData\MyDB_Secondary.ndf' -AsSpec

            $initialFileCount = $mockFileGroupObject.Files.Count

            $result = New-SqlDscDataFile -FileGroup $mockFileGroupObject -DataFileSpec $fileSpec -PassThru -Force

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockFileGroupObject.Files.Count | Should-Be ($initialFileCount + 1)
        }
    }
}
