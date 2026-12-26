[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'New-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'New-SqlDscAuditSpecification'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedParameters         = '[-ServerObject] <Server> [-Name] <string> [-AuditName] <string> [-ActionGroups] <string[]> [-Enabled] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
        )
    }

    Context 'When the specification was created but enabling fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith {
                [Microsoft.SqlServer.Management.Smo.Audit]::new($ServerObject, $Name)
            }

            Mock -CommandName Enable-SqlDscAuditSpecification -MockWith { throw 'Enable failed' }
        }

        It 'Should keep the new specification and stop with the creation and enable results' {
            $mockError = { $mockServer | New-SqlDscAuditSpecification @mockParameters -Enabled } |
                Should-Throw -AllowNonTerminatingError

            $mockServer.ServerAuditSpecifications['Logins'].Enabled | Should-BeFalse
            $mockMessage = InModuleScope -ScriptBlock { $script:localizedData.New_SqlDscAuditSpecification_EnableFailed }
            $mockExpected = $mockMessage -f 'Logins', 'History', 'FailedLoginGroup, SuccessfulLoginGroup', 'Enable failed'
            $mockError.ErrorDetails.Message | Should-Be $mockExpected
        }
    }

    It 'Should have exactly one parameter set' {
        (Get-Command -Name 'New-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach $mockSets {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach $mockSets {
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
        $mockOutputTypes = @((Get-Command -Name 'New-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @() -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'New-SqlDscAuditSpecification').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    BeforeEach {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Finance')
        $mockParameters = @{
            Name         = 'Logins'
            AuditName    = 'History'
            ActionGroups = @('FailedLoginGroup', 'FailedLoginGroup', 'SuccessfulLoginGroup')
            Force        = $true
        }
    }

    Context 'When the audit exists' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith {
                $mockAudit = [Microsoft.SqlServer.Management.Smo.Audit]::new($ServerObject, $Name)
                $mockAudit.Guid = [System.Guid]::Empty
                return $mockAudit
            }
        }

        It 'Should create a disabled specification with each requested group once' {
            $mockServer | New-SqlDscAuditSpecification @mockParameters

            $mockItem = $mockServer.ServerAuditSpecifications['Logins']
            $mockItem.AuditName | Should-Be 'History'
            $mockItem.EnableCount | Should-Be 0
            $mockItem.CreateCount | Should-Be 1
            Should-BeCollection -Actual $mockItem.Details.Action -Expected @('FailedLoginGroup', 'SuccessfulLoginGroup') -IgnoreOrder
            Should-Invoke -CommandName Get-SqlDscAudit -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'History' -and $Refresh
            }
        }

        It 'Should enable a new specification on request' {
            $mockServer | New-SqlDscAuditSpecification @mockParameters -Enabled

            $mockServer.ServerAuditSpecifications['Logins'].EnableCount | Should-Be 1
        }

        It 'Should refuse a second specification for the same audit even with Force' {
            $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Other')
            $mockServer.ServerAuditSpecifications.Add($mockItem)

            $mockError = { $mockServer | New-SqlDscAuditSpecification @mockParameters -ErrorAction 'Stop' } |
                Should-Throw

            $mockError.FullyQualifiedErrorId | Should-BeLikeString 'NSDAS0004*'
            $mockServer.ServerAuditSpecifications.Count | Should-Be 1
            $mockItem.DropCount | Should-Be 0
        }

        It 'Should skip creation with WhatIf' {
            $mockServer | New-SqlDscAuditSpecification @mockParameters -WhatIf

            $mockServer.ServerAuditSpecifications.Count | Should-Be 0
        }
    }

    Context 'When the audit lookup fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscAudit -MockWith { throw 'Read failed' }
        }

        It 'Should stop before creation' {
            $null = { $mockServer | New-SqlDscAuditSpecification @mockParameters -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Read failed*'

            $mockServer.ServerAuditSpecifications.Count | Should-Be 0
        }
    }
}
