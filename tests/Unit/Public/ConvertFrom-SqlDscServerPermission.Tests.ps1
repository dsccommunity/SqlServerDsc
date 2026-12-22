[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertFrom-SqlDscServerPermission' -Tag 'Public' {
    BeforeAll {
        $mockPermission = InModuleScope -ScriptBlock {
            [ServerPermission] @{
                State      = 'Grant'
                Permission = @(
                    'ConnectSql'
                    'AlterAnyAvailabilityGroup'
                )
            }
        }
    }

    It 'Should return the correct values' {
        $mockResult = ConvertFrom-SqlDscServerPermission -Permission $mockPermission

        $mockResult.ConnectSql | Should-BeTrue
        $mockResult.AlterAnyAvailabilityGroup | Should-BeTrue
        $mockResult.AlterAnyLogin | Should-BeNull
    }

    Context 'When passing ServerPermissionInfo over the pipeline' {
        It 'Should return the correct values' {
            $mockResult = $mockPermission | ConvertFrom-SqlDscServerPermission

            $mockResult.ConnectSql | Should-BeTrue
            $mockResult.AlterAnyAvailabilityGroup | Should-BeTrue
            $mockResult.AlterAnyLogin | Should-BeNull
        }
    }
}
