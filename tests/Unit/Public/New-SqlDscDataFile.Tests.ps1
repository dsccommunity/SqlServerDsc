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
            $result = @()
            $commandError = $null

            try
            {
                $null = New-SqlDscDataFile @parameters -ErrorAction 'Stop' -OutVariable +result
            }
            catch [System.Management.Automation.MethodInvocationException]
            {
                $commandError = $_
            }

            $commandError.Exception.GetBaseException().Message | Should-Be 'Data file addition failed'
            $result.Count | Should-Be 0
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

    Context 'Parameter validation' {
        It 'Should have the correct parameters in parameter set Standard' -ForEach @(
            @{
                ExpectedParameterSetName = 'Standard'
                ExpectedParameters = '-FileGroup <FileGroup> -Name <string> -FileName <string> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscDataFile').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have the correct parameters in parameter set FromSpec' -ForEach @(
            @{
                ExpectedParameterSetName = 'FromSpec'
                ExpectedParameters = '-FileGroup <FileGroup> -DataFileSpec <DatabaseFileSpec> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscDataFile').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have the correct parameters in parameter set AsSpec' -ForEach @(
            @{
                ExpectedParameterSetName = 'AsSpec'
                ExpectedParameters = '-Name <string> -FileName <string> -AsSpec [-Size <double>] [-MaxSize <double>] [-Growth <double>] [-GrowthType <string>] [-IsPrimaryFile] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'New-SqlDscDataFile').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have FileGroup as a mandatory parameter in Standard parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['FileGroup']
            $standardSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'Standard' }
            $standardSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have FileGroup as a mandatory parameter in FromSpec parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['FileGroup']
            $fromSpecSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'FromSpec' }
            $fromSpecSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have Name as a mandatory parameter in Standard parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['Name']
            $standardSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'Standard' }
            $standardSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have Name as a mandatory parameter in AsSpec parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['Name']
            $asSpecSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'AsSpec' }
            $asSpecSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have FileName as a mandatory parameter in Standard parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['FileName']
            $standardSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'Standard' }
            $standardSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have FileName as a mandatory parameter in AsSpec parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['FileName']
            $asSpecSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'AsSpec' }
            $asSpecSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have DataFileSpec as a mandatory parameter in FromSpec parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['DataFileSpec']
            $fromSpecSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'FromSpec' }
            $fromSpecSetAttribute.Mandatory | Should-BeTrue
        }

        It 'Should have ValidateNotNull attribute on DataFileSpec parameter' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['DataFileSpec']
            $validateNotNullAttribute = $parameterInfo.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateNotNullAttribute] }
            $validateNotNullAttribute | Should-BeTruthy
        }

        It 'Should have AsSpec as a mandatory parameter in AsSpec parameter set' {
            $parameterInfo = (Get-Command -Name 'New-SqlDscDataFile').Parameters['AsSpec']
            $asSpecSetAttribute = $parameterInfo.Attributes | Where-Object { $_.ParameterSetName -eq 'AsSpec' }
            $asSpecSetAttribute.Mandatory | Should-BeTrue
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
