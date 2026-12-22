[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlDscEditionName' {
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
