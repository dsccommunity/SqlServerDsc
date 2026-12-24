[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertTo-SqlString' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'ConvertTo-SqlString').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'ConvertTo-SqlString').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
            }
        }
    }

    Context 'When escaping single quotes' {
        It 'Should escape a single quote in a string' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text "O'Brien"

                $result | Should-Be "O''Brien"
            }
        }

        It 'Should escape multiple single quotes in a string' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text "O'Brien's"

                $result | Should-Be "O''Brien''s"
            }
        }

        It 'Should return the same string when no single quotes present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text 'Smith'

                $result | Should-Be 'Smith'
            }
        }
    }

    Context 'When handling special characters' {
        It 'Should escape single quotes in passwords with special characters' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text "Pass'word;--123"

                $result | Should-Be "Pass''word;--123"
            }
        }

        It 'Should handle string with only single quotes' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text "'''"

                $result | Should-Be "''''''"
            }
        }

        It 'Should handle empty string' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = ConvertTo-SqlString -Text ''

                $result | Should-Be ''
            }
        }
    }

    Context 'When used with ConvertTo-EscapedQueryString' {
        It 'Should produce matching escaped values for redaction' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $password = "Pass'word;123"
                $escapedPassword = ConvertTo-SqlString -Text $password

                $query = ConvertTo-EscapedQueryString -Query "EXECUTE sp_test @password = N'{0}';" -Argument $password

                # The escaped password should appear in the query
                $query | Should-BeLikeString "*$escapedPassword*"

                # The escaped password should be "Pass''word;123"
                $escapedPassword | Should-Be "Pass''word;123"
            }
        }
    }
}
