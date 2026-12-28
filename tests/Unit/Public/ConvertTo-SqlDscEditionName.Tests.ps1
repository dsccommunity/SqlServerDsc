[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscEditionName' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'ConvertTo-SqlDscEditionName').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
        @{
            MockCommandName        = 'ConvertTo-SqlDscEditionName'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-Id] <uint> [<CommonParameters>]'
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

    It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
        @{
            MockCommandName        = 'ConvertTo-SqlDscEditionName'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-Id] <uint32> [<CommonParameters>]'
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
        $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlDscEditionName').OutputType.Name)
        $mockExpectedOutputTypes = @('System.Management.Automation.PSCustomObject')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    Context 'When converting a known EditionId' {
        BeforeAll {
            $testEditionId = 2176971986

            $mockExpectedResult = @{
                EditionId = 2176971986
                Edition = 'Developer'
                EditionName = 'SQL Server Developer'
            }
        }

        It 'Should return the correct information' {
            $result = ConvertTo-SqlDscEditionName -Id $testEditionId

            $result.EditionId | Should-Be $mockExpectedResult.EditionId
            $result.Edition | Should-Be $mockExpectedResult.Edition
            $result.EditionName | Should-Be $mockExpectedResult.EditionName

            $result | Should-HaveType 'System.Management.Automation.PSCustomObject'
        }
    }

    Context 'When converting a second known EditionId' {
        BeforeAll {
            $testEditionId = 2017617798
            $mockExpectedResult = @{
                EditionId = 2017617798
                Edition = 'Developer'
                EditionName = 'Power BI Report Server - Developer'
            }
        }

        It 'Should return the correct information' {
            $result = ConvertTo-SqlDscEditionName -Id $testEditionId

            $result.EditionId | Should-Be $mockExpectedResult.EditionId
            $result.Edition | Should-Be $mockExpectedResult.Edition
            $result.EditionName | Should-Be $mockExpectedResult.EditionName
        }
    }

    Context 'When converting an unknown EditionId' {
        BeforeAll {
            $testEditionId = 99999
            $mockExpectedResult = @{
                EditionId = 99999
                Edition = 'Unknown'
                EditionName = 'Unknown'
            }
        }

        It 'Should return Unknown for unknown EditionId' {
            $result = ConvertTo-SqlDscEditionName -Id $testEditionId

            $result.EditionId | Should-Be $mockExpectedResult.EditionId
            $result.Edition | Should-Be $mockExpectedResult.Edition
            $result.EditionName | Should-Be $mockExpectedResult.EditionName
        }
    }
}
