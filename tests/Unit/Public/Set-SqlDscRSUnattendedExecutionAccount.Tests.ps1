[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSUnattendedExecutionAccount' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [-Credential] <pscredential> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscRSUnattendedExecutionAccount').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When setting unattended execution account successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set unattended execution account without errors' {
            $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetUnattendedExecutionAccount' -and
                $Arguments.UserName -eq 'DOMAIN\ExecutionAccount'
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting unattended execution account with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When setting unattended execution account with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set unattended execution account without confirmation' {
            $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetUnattendedExecutionAccount() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -Confirm:$false } | Should-Throw -FullyQualifiedErrorId 'SSRSUEA0001,Set-SqlDscRSUnattendedExecutionAccount'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $mockCimInstance | Set-SqlDscRSUnattendedExecutionAccount -Credential $mockCredential -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ExecutionAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set unattended execution account' {
            Set-SqlDscRSUnattendedExecutionAccount -Configuration $mockCimInstance -Credential $mockCredential -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
