[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Assert-SqlDscDatabaseEngineBuild' {
    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Assert-SqlDscDatabaseEngineBuild').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Assert-SqlDscDatabaseEngineBuild'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-InstanceName] <string> [-ExpectedVersion] <version> [[-ExpectedKB] <string>] [[-ExpectedServicingBranch] <string>] [<CommonParameters>]'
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
            MockCommandName                = 'Assert-SqlDscDatabaseEngineBuild'
            MockParameterSetName           = '__AllParameterSets'
            MockExpectedPipelineParameters = @('InstanceName')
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

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockCommandName    = 'Assert-SqlDscDatabaseEngineBuild'
            MockParameterName  = 'ExpectedServicingBranch'
            MockExpectedValues = @('Rtm', 'Gdr', 'CumulativeUpdate')
        }
    ) {
        $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should declare no output types' {
        (Get-Command -Name 'Assert-SqlDscDatabaseEngineBuild').OutputType.Count | Should-Be 0
    }

    Context 'When the instance runs CU14' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    InstanceName    = $InstanceName
                    Status          = 'Running'
                    Version         = [System.Version] '16.0.4135.4'
                    KB              = 'KB5038325'
                    ServicingBranch = 'CumulativeUpdate'
                }
            }
        }

        It 'Should accept the exact build with KB input <MockKB> and return no output' -ForEach @(
            @{ MockKB = 'KB5038325' }
            @{ MockKB = '5038325' }
        ) {
            $mockExpected = @{
                InstanceName            = 'Sales'
                ExpectedVersion         = '16.0.4135.4'
                ExpectedKB              = $MockKB
                ExpectedServicingBranch = 'CumulativeUpdate'
            }

            $mockResult = Assert-SqlDscDatabaseEngineBuild @mockExpected

            $mockResult | Should-BeNull
            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'Sales'
            }
        }

        It 'Should check each pipeline instance against the version alone' {
            $mockResult = 'Sales', 'Reports' | Assert-SqlDscDatabaseEngineBuild -ExpectedVersion '16.0.4135.4'

            $mockResult | Should-BeNull
            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'Sales'
            }
            Should-Invoke -CommandName Get-SqlDscDatabaseEngineBuild -Exactly -Times 1 -Scope It -ParameterFilter {
                $InstanceName -eq 'Reports'
            }
        }

        It 'Should reject a different exact version <MockExpectedVersion> and stop the pipeline' -ForEach @(
            @{ MockExpectedVersion = '16.0.4003.1' }
            @{ MockExpectedVersion = '16.0.4140.3' }
        ) {
            $mockMessage = InModuleScope -ScriptBlock { $script:localizedData.Assert_SqlDscDatabaseEngineBuild_VersionMismatch }
            $mockMessage = $mockMessage -f 'Sales', $MockExpectedVersion, '16.0.4135.4'

            $mockError = {
                'Sales', 'Reports' | Assert-SqlDscDatabaseEngineBuild -ExpectedVersion $MockExpectedVersion
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ASDDEB0002,Assert-SqlDscDatabaseEngineBuild'

            $mockError.Exception.Message | Should-Be $mockMessage
            $mockError.TargetObject.InstanceName | Should-Be 'Sales'
            Should-NotInvoke -CommandName Get-SqlDscDatabaseEngineBuild -ParameterFilter { $InstanceName -eq 'Reports' }
        }

        It 'Should reject a different KB even if the build matches' {
            $null = {
                Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4' -ExpectedKB 'KB5022375'
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ASDDEB0003,Assert-SqlDscDatabaseEngineBuild'
        }

        It 'Should reject a different branch even if the build matches' {
            $null = {
                Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4' -ExpectedServicingBranch 'Gdr'
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ASDDEB0004,Assert-SqlDscDatabaseEngineBuild'
        }
    }

    Context 'When the instance is stopped' {
        BeforeAll {
            Mock -CommandName Get-SqlDscDatabaseEngineBuild -MockWith {
                [PSCustomObject] @{
                    Status            = 'Stopped'
                    RegisteredVersion = [System.Version] '16.0.4135.4'
                }
            }
        }

        It 'Should reject a matching registered version without a running instance' {
            $null = {
                Assert-SqlDscDatabaseEngineBuild -InstanceName 'Sales' -ExpectedVersion '16.0.4135.4'
            } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ASDDEB0001,Assert-SqlDscDatabaseEngineBuild'
        }
    }

    Context 'When the build lookup reports a non-terminating error' {
        BeforeAll {
            Mock -CommandName Get-ComputerName -MockWith { 'TestNode' }
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw 'Instance discovery failed.'
            }
        }

        It 'Should propagate the lookup error and skip later instances' {
            $null = {
                'Sales', 'Reports' | Assert-SqlDscDatabaseEngineBuild -ExpectedVersion '16.0.4135.4'
            } | Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Instance discovery failed.'

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance -ParameterFilter { $InstanceName -eq 'Reports' }
        }
    }
}
