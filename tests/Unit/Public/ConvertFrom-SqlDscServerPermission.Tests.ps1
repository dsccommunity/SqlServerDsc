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

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'ConvertFrom-SqlDscServerPermission').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'ConvertFrom-SqlDscServerPermission'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-Permission] <ServerPermission> [<CommonParameters>]'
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
            MockCommandName                = 'ConvertFrom-SqlDscServerPermission'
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
        $mockOutputTypes = @((Get-Command -Name 'ConvertFrom-SqlDscServerPermission').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.ServerPermissionSet')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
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
