[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSSmtpConfiguration' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Set-SqlDscRSSmtpConfiguration').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscRSSmtpConfiguration'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-SmtpServer] <string> [-SenderEmailAddress] <string> [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Set-SqlDscRSSmtpConfiguration'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscRSSmtpConfiguration').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscRSSmtpConfiguration').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Object') -IgnoreOrder
        }
    }

    Context 'When validating parameter attributes' {
        BeforeAll {
            $commandMetadata = Get-Command -Name 'Set-SqlDscRSSmtpConfiguration'
        }

        Context 'When validating the Configuration parameter' {
            BeforeAll {
                $configurationParameter = $commandMetadata.Parameters['Configuration']
            }

            It 'Should have Position set to 0' {
                $configurationParameter.Attributes.Position | Should-ContainCollection 0
            }
        }

        Context 'When validating the SmtpServer parameter' {
            BeforeAll {
                $smtpServerParameter = $commandMetadata.Parameters['SmtpServer']
            }

            It 'Should have Position set to 1' {
                $smtpServerParameter.Attributes.Position | Should-ContainCollection 1
            }
        }

        Context 'When validating the SenderEmailAddress parameter' {
            BeforeAll {
                $senderEmailAddressParameter = $commandMetadata.Parameters['SenderEmailAddress']
            }

            It 'Should have Position set to 2' {
                $senderEmailAddressParameter.Attributes.Position | Should-ContainCollection 2
            }
        }
    }

    Context 'When setting SMTP configuration successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set SMTP configuration without errors' {
            $null = $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetEmailConfiguration' -and
                $Arguments.SendUsingSMTPServer -eq $true -and
                $Arguments.SMTPServer -eq 'smtp.example.com' -and
                $Arguments.SenderEmailAddress -eq 'reports@example.com'
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting SMTP configuration with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When setting SMTP configuration with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set SMTP configuration without confirmation' {
            $null = $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method SetEmailConfiguration() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -Confirm:$false } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'SSRSSC0001,Set-SqlDscRSSmtpConfiguration'
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $null = $mockCimInstance | Set-SqlDscRSSmtpConfiguration -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set SMTP configuration' {
            $null = Set-SqlDscRSSmtpConfiguration -Configuration $mockCimInstance -SmtpServer 'smtp.example.com' -SenderEmailAddress 'reports@example.com' -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }
}
