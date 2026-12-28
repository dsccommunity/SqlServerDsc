[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscDataFile' -Tag 'Public' {
    Context 'When converting a DatabaseFileSpec to SMO DataFile' {
        BeforeAll {
            # Create mock FileGroup
            $mockFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $mockFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'PRIMARY' -Force
        }

        It 'Should convert a basic file spec with only required properties' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result | Should-BeTruthy
            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.DataFile'
            $result.Name | Should-Be 'TestFile'
            $result.FileName | Should-Be 'C:\SQLData\TestFile.mdf'
        }

        It 'Should convert a file spec with all optional properties set' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' `
                -Size 102400 -MaxSize 512000 -Growth 10240 -GrowthType 'KB' -IsPrimaryFile -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestFile'
            $result.FileName | Should-Be 'C:\SQLData\TestFile.mdf'
            $result.Size | Should-Be 102400
            $result.MaxSize | Should-Be 512000
            $result.Growth | Should-Be 10240
            $result.GrowthType | Should-Be 'KB'
            $result.IsPrimaryFile | Should-Be $true
        }

        It 'Should convert a file spec with Size property' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -Size 204800 -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result.Size | Should-Be 204800
        }

        It 'Should convert a file spec with MaxSize property' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -MaxSize 1024000 -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result.MaxSize | Should-Be 1024000
        }

        It 'Should convert a file spec with Growth property' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -Growth 20480 -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result.Growth | Should-Be 20480
        }

        It 'Should convert a file spec with GrowthType property set to Percent' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -GrowthType 'Percent' -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result.GrowthType | Should-Be 'Percent'
        }

        It 'Should convert a file spec with IsPrimaryFile property' {
            $fileSpec = New-SqlDscDataFile -Name 'TestFile' -FileName 'C:\SQLData\TestFile.mdf' -IsPrimaryFile -AsSpec

            $result = ConvertTo-SqlDscDataFile -FileGroupObject $mockFileGroup -DataFileSpec $fileSpec

            $result.IsPrimaryFile | Should-Be $true
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'ConvertTo-SqlDscDataFile').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'ConvertTo-SqlDscDataFile'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-FileGroupObject] <FileGroup> [-DataFileSpec] <DatabaseFileSpec> [<CommonParameters>]'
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
            $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlDscDataFile').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.DataFile')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
