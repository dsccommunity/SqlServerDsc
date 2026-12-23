[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-SqlDscRSInstalled' {
    Context 'When Get-SqlDscRSSetupConfiguration fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            }
        }

        It 'Should report the read error and let the caller continue' {
            $result = Invoke-DefaultErrorAction -ScriptBlock { Test-SqlDscRSInstalled -InstanceName 'SSRS' }

            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeFalse
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.Message | Should-Be 'Access denied'
            $result.Continued | Should-BeTrue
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
        }
    }

    Context 'When the instance is found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstallFolder = 'C:\Program Files\Microsoft SQL Server Reporting Services'
                }
            }
        }

        It 'Should return $true when the instance exists' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeTrue

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS' -and $RegistryOnly
            } -Scope It -Times 1
        }
    }

    Context 'When the instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return $null
            }
        }

        It 'Should return $false when the instance does not exist' {
            $result = Test-SqlDscRSInstalled -InstanceName 'SSRS'

            $result | Should-BeFalse

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -ParameterFilter {
                $InstanceName -eq 'SSRS' -and $RegistryOnly
            } -Scope It -Times 1
        }
    }
}
