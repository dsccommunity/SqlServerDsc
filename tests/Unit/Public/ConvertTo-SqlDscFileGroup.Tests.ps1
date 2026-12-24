[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscFileGroup' -Tag 'Public' {
    Context 'When converting a DatabaseFileGroupSpec to SMO FileGroup' {
        BeforeAll {
            # Create mock Database
            $mockDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'TestDatabase' -Force
        }

        It 'Should convert a basic file group spec with only required properties' {
            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $result.Name | Should-Be 'PRIMARY'
        }

        It 'Should convert a file group spec with ReadOnly property' {
            $fileGroupSpec = New-SqlDscFileGroup -Name 'READONLY_FG' -ReadOnly -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'READONLY_FG'
            $result.ReadOnly | Should-Be $true
        }

        It 'Should convert a file group spec with IsDefault property' {
            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -IsDefault -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'PRIMARY'
            $result.IsDefault | Should-Be $true
        }

        It 'Should convert a file group spec with a single data file' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -AsSpec
            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($fileSpec) -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'PRIMARY'
            $result.Files.Count | Should-Be 1
            $result.Files[0].Name | Should-Be 'TestFile'
            $result.Files[0].FileName | Should-Be 'C:\SQLData\TestFile.mdf'
        }

        It 'Should convert a file group spec with multiple data files' {
            $fileSpec1 = New-SqlDscDataFile -Name 'TestFile1' -FileName 'C:\SQLData\TestFile1.ndf' -Size 102400 -AsSpec
            $fileSpec2 = New-SqlDscDataFile -Name 'TestFile2' -FileName 'C:\SQLData\TestFile2.ndf' -Size 204800 -AsSpec
            $fileGroupSpec = New-SqlDscFileGroup -Name 'SECONDARY' -Files @($fileSpec1, $fileSpec2) -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'SECONDARY'
            $result.Files.Count | Should-Be 2
            $result.Files[0].Name | Should-Be 'TestFile1'
            $result.Files[0].Size | Should-Be 102400
            $result.Files[1].Name | Should-Be 'TestFile2'
            $result.Files[1].Size | Should-Be 204800
        }

        It 'Should convert a file group spec with all properties and multiple files' {
            $primaryFile = New-SqlDscDataFile -Name 'PrimaryFile' -FileName 'C:\SQLData\Primary.mdf' `
                -Size 102400 -MaxSize 512000 -Growth 10240 -GrowthType 'KB' -IsPrimaryFile -AsSpec

            $secondaryFile = New-SqlDscDataFile -Name 'SecondaryFile' -FileName 'C:\SQLData\Secondary.ndf' `
                -Size 204800 -MaxSize 1024000 -Growth 20480 -GrowthType 'KB' -AsSpec

            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($primaryFile, $secondaryFile) `
                -IsDefault -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'PRIMARY'
            $result.IsDefault | Should-Be $true
            $result.Files.Count | Should-Be 2
            $result.Files[0].Name | Should-Be 'PrimaryFile'
            $result.Files[0].IsPrimaryFile | Should-Be $true
            $result.Files[1].Name | Should-Be 'SecondaryFile'
        }

        It 'Should convert a file group spec without files (empty Files array)' {
            $fileGroupSpec = New-SqlDscFileGroup -Name 'EMPTY_FG' -AsSpec

            $result = ConvertTo-SqlDscFileGroup -DatabaseObject $mockDatabase -FileGroupSpec $fileGroupSpec

            $result.Name | Should-Be 'EMPTY_FG'
            $result.Files.Count | Should-Be 0
        }
    }

    Context 'When a required file cannot be converted' {
        BeforeAll {
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
            $primaryFile = New-SqlDscDataFile -Name 'PrimaryFile' -FileName 'C:\SQLData\Primary.mdf' -IsPrimaryFile -AsSpec
            $failedFile = New-SqlDscDataFile -Name 'FailedFile' -FileName 'C:\SQLData\Failed.ndf' -AsSpec
            $nextFile = New-SqlDscDataFile -Name 'NextFile' -FileName 'C:\SQLData\Next.ndf' -AsSpec
            $fileGroupSpec = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($primaryFile, $failedFile, $nextFile) -AsSpec

            Mock -CommandName ConvertTo-SqlDscDataFile -MockWith {
                return [Microsoft.SqlServer.Management.Smo.DataFile]::new($FileGroupObject, $DataFileSpec.Name)
            }

            Mock -CommandName ConvertTo-SqlDscDataFile -ParameterFilter { $DataFileSpec.Name -eq 'FailedFile' } -MockWith {
                throw [System.InvalidOperationException]::new('Data file conversion failed')
            }
        }

        It 'Should report the conversion failure without returning a partial file group' {
            $parameters = @{
                DatabaseObject = $mockDatabase
                FileGroupSpec  = $fileGroupSpec
                ErrorAction    = 'Stop'
            }
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                ConvertTo-SqlDscFileGroup @parameters |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.Exception.Message | Should-Be 'Data file conversion failed'
            $mockResult.Count | Should-Be 0
            $mockDatabase.FileGroups.Count | Should-Be 0
            Should-Invoke -CommandName ConvertTo-SqlDscDataFile -Exactly -Times 1 -Scope It -ParameterFilter {
                $DataFileSpec.Name -eq 'PrimaryFile'
            }
            Should-Invoke -CommandName ConvertTo-SqlDscDataFile -Exactly -Times 1 -Scope It -ParameterFilter {
                $DataFileSpec.Name -eq 'FailedFile'
            }
            Should-NotInvoke -CommandName ConvertTo-SqlDscDataFile -ParameterFilter {
                $DataFileSpec.Name -eq 'NextFile'
            }
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'ConvertTo-SqlDscFileGroup').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'ConvertTo-SqlDscFileGroup'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-DatabaseObject] <Database> [-FileGroupSpec] <DatabaseFileGroupSpec> [<CommonParameters>]'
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

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlDscFileGroup').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.FileGroup')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
