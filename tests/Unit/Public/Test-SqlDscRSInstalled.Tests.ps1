[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSInstalled' {
    BeforeAll {
        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw [System.UnauthorizedAccessException]::new('Access denied')
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'Test-SqlDscRSInstalled').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'Test-SqlDscRSInstalled'
            MockParameterSetName   = '__AllParameterSets'
            MockExpectedParameters = '[-InstanceName] <string> [<CommonParameters>]'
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
        $mockOutputTypes = @((Get-Command -Name 'Test-SqlDscRSInstalled').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
    }

    Context 'When Get-SqlDscInstalledInstance fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should report the read error and return false' {
            $records = @(Test-SqlDscRSInstalled -InstanceName 'SSRS' -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-BeFalse
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception.Message | Should-Be 'Access denied'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }

        It 'Should pass the original exception to a guarded caller' {
            $failure = $null
            $result = $null

            try
            {
                $result = Test-SqlDscRSInstalled -InstanceName 'SSRS' -ErrorAction 'Stop'
            }
            catch [System.UnauthorizedAccessException]
            {
                $failure = $_
            }

            $failure.Exception.Message | Should-Be 'Access denied'
            $result | Should-BeNull

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }

    Context 'When the instance is found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'MSRS13.SSRS'
                }
            }
        }

        It 'Should confirm installation from the instance registration' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS' -and $ServiceType -eq 'ReportingServices' -and $ErrorAction -eq 'Stop'
            } -Scope It -Times 1
            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }

    Context 'When the instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return $null
            }
        }

        It 'Should return false for an absent instance' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeFalse

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS' -and $ServiceType -eq 'ReportingServices' -and $ErrorAction -eq 'Stop'
            } -Scope It -Times 1
            Should-NotInvoke -CommandName Get-RegistryPropertyValue
        }
    }
}
