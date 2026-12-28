[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'ConvertFrom-SqlDscDatabasePermission' -Tag 'Public' {
    BeforeAll {
        $mockPermission = InModuleScope -ScriptBlock {
            [DatabasePermission] @{
                State      = 'Grant'
                Permission = @(
                    'Connect'
                    'Alter'
                )
            }
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'ConvertFrom-SqlDscDatabasePermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'ConvertFrom-SqlDscDatabasePermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-Permission] <DatabasePermission> [<CommonParameters>]'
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
            MockCommandName                = 'ConvertFrom-SqlDscDatabasePermission'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('Permission')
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

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'ConvertFrom-SqlDscDatabasePermission').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.DatabasePermissionSet')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    It 'Should return the correct values' {
        $mockResult = ConvertFrom-SqlDscDatabasePermission -Permission $mockPermission

        $mockResult.Connect | Should-BeTrue
        $mockResult.Alter | Should-BeTrue
        $mockResult.Update | Should-BeFalse
    }

    Context 'When passing DatabasePermissionInfo over the pipeline' {
        It 'Should return the correct values' {
            $mockResult = $mockPermission | ConvertFrom-SqlDscDatabasePermission

            $mockResult.Connect | Should-BeTrue
            $mockResult.Alter | Should-BeTrue
            $mockResult.Update | Should-BeFalse
        }
    }

    Context 'When passing multiple DatabasePermission objects over the pipeline' {
        It 'Should consolidate all permissions into a single DatabasePermissionSet' {
            $mockPermission1 = InModuleScope -ScriptBlock {
                [DatabasePermission] @{
                    State      = 'Grant'
                    Permission = @(
                        'Connect'
                        'Alter'
                    )
                }
            }

            $mockPermission2 = InModuleScope -ScriptBlock {
                [DatabasePermission] @{
                    State      = 'Grant'
                    Permission = @(
                        'Update'
                        'Delete'
                    )
                }
            }

            $mockResult = @($mockPermission1, $mockPermission2) | ConvertFrom-SqlDscDatabasePermission

            # Verify permissions from first object are set
            $mockResult.Connect | Should-BeTrue
            $mockResult.Alter | Should-BeTrue

            # Verify permissions from second object are set
            $mockResult.Update | Should-BeTrue
            $mockResult.Delete | Should-BeTrue

            # Verify a permission not specified in either object remains false
            $mockResult.Insert | Should-BeFalse
        }
    }

    Context 'When passing a DatabasePermission object with empty permissions' {
        It 'Should return a DatabasePermissionSet with all permissions set to false' {
            $mockEmptyPermission = InModuleScope -ScriptBlock {
                [DatabasePermission] @{
                    State      = 'Grant'
                    Permission = @()
                }
            }

            $mockResult = ConvertFrom-SqlDscDatabasePermission -Permission $mockEmptyPermission

            # Verify that common permissions remain false when no permissions are specified
            $mockResult.Connect | Should-BeFalse
            $mockResult.Alter | Should-BeFalse
            $mockResult.Update | Should-BeFalse
            $mockResult.Delete | Should-BeFalse
            $mockResult.Insert | Should-BeFalse
        }

        It 'Should return a DatabasePermissionSet with all permissions set to false when passed over the pipeline' {
            $mockEmptyPermission = InModuleScope -ScriptBlock {
                [DatabasePermission] @{
                    State      = 'Grant'
                    Permission = @()
                }
            }

            $mockResult = $mockEmptyPermission | ConvertFrom-SqlDscDatabasePermission

            # Verify that common permissions remain false when no permissions are specified
            $mockResult.Connect | Should-BeFalse
            $mockResult.Alter | Should-BeFalse
            $mockResult.Update | Should-BeFalse
            $mockResult.Delete | Should-BeFalse
            $mockResult.Insert | Should-BeFalse
        }
    }
}
