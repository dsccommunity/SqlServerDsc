Describe 'Get-CommandParameter' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-CommandParameter').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-CommandParameter').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String[]') -IgnoreOrder
            }
        }
    }

    Context 'When common parameters cannot be removed' {
        BeforeAll {
            Mock -CommandName Remove-CommonParameter -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            InModuleScope -ScriptBlock {
                $mockCommand = Get-Command -Name Get-SqlDscDatabase

                Set-StrictMode -Version 1.0
                $null = { Get-CommandParameter -Command $mockCommand } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When getting command parameters' {
        It 'Should return all parameters excluding common parameters when no exclude list is provided' {
            InModuleScope -ScriptBlock {
                function Test-Function
                {
                    [CmdletBinding()]
                    param
                    (
                        [Parameter(Mandatory = $true)]
                        [System.String]
                        $RequiredParam,

                        [Parameter()]
                        [System.String]
                        $OptionalParam1,

                        [Parameter()]
                        [System.String]
                        $OptionalParam2,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $PassThru,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $Force
                    )
                }

                $commandInfo = Get-Command Test-Function
                $result = Get-CommandParameter -Command $commandInfo

                $result | Should-ContainCollection 'RequiredParam'
                $result | Should-ContainCollection 'OptionalParam1'
                $result | Should-ContainCollection 'OptionalParam2'
                $result | Should-ContainCollection 'PassThru'
                $result | Should-ContainCollection 'Force'
                $result | Should-NotContainCollection 'Verbose'
                $result | Should-NotContainCollection 'Debug'
                $result | Should-NotContainCollection 'ErrorAction'
            }
        }

        It 'Should exclude specified parameters and common parameters' {
            InModuleScope -ScriptBlock {
                function Test-Function
                {
                    [CmdletBinding()]
                    param
                    (
                        [Parameter(Mandatory = $true)]
                        [System.String]
                        $RequiredParam,

                        [Parameter()]
                        [System.String]
                        $OptionalParam1,

                        [Parameter()]
                        [System.String]
                        $OptionalParam2,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $PassThru,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $Force
                    )
                }

                $commandInfo = Get-Command Test-Function
                $result = Get-CommandParameter -Command $commandInfo -Exclude @('RequiredParam', 'PassThru', 'Force')

                $result | Should-NotContainCollection 'RequiredParam'
                $result | Should-ContainCollection 'OptionalParam1'
                $result | Should-ContainCollection 'OptionalParam2'
                $result | Should-NotContainCollection 'PassThru'
                $result | Should-NotContainCollection 'Force'
                $result | Should-NotContainCollection 'Verbose'
                $result | Should-NotContainCollection 'Debug'
            }
        }

        It 'Should return empty array when all parameters are excluded' {
            InModuleScope -ScriptBlock {
                function Test-Function
                {
                    [CmdletBinding()]
                    param
                    (
                        [Parameter(Mandatory = $true)]
                        [System.String]
                        $RequiredParam,

                        [Parameter()]
                        [System.String]
                        $OptionalParam1,

                        [Parameter()]
                        [System.String]
                        $OptionalParam2,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $PassThru,

                        [Parameter()]
                        [System.Management.Automation.SwitchParameter]
                        $Force
                    )
                }

                $commandInfo = Get-Command Test-Function
                $result = Get-CommandParameter -Command $commandInfo -Exclude @('RequiredParam', 'OptionalParam1', 'OptionalParam2', 'PassThru', 'Force')

                $result | Should-BeFalsy
            }
        }

        It 'Should handle empty parameter hashtable' {
            InModuleScope -ScriptBlock {
                # Create a mock function with no parameters
                function Test-EmptyFunction { }
                $commandInfo = Get-Command Test-EmptyFunction
                $result = Get-CommandParameter -Command $commandInfo

                $result | Should-BeFalsy
            }
        }
    }
}
