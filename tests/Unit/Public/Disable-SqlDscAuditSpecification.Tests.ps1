[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Disable-SqlDscAuditSpecification' -Tag 'Public' {
    BeforeDiscovery {
        $mockSets = @(
            @{
                MockCommandName                = 'Disable-SqlDscAuditSpecification'
                MockParameterSetName           = 'ServerObject'
                MockExpectedParameters         = '-ServerObject <Server> -Name <string> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'Disable-SqlDscAuditSpecification'
                MockParameterSetName           = 'AuditSpecificationObject'
                MockExpectedParameters         = '-AuditSpecificationObject <ServerAuditSpecification> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
                MockExpectedPipelineParameters = @('AuditSpecificationObject')
            }
        )
    }

    It 'Should have exactly two parameter sets' {
        (Get-Command -Name 'Disable-SqlDscAuditSpecification').ParameterSets.Count | Should-Be 2
    }

    It 'Should use ServerObject as the default parameter set' {
        (Get-Command -Name 'Disable-SqlDscAuditSpecification').DefaultParameterSet | Should-Be 'ServerObject'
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
        $mockOutputTypes = @((Get-Command -Name 'Disable-SqlDscAuditSpecification').OutputType | Select-Object -ExpandProperty Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @() -IgnoreOrder
    }

    It 'Should have ConfirmImpact set to High' {
        $mockCmdletBinding = (Get-Command -Name 'Disable-SqlDscAuditSpecification').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'High'
    }

    BeforeEach {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Finance')
        $mockItem = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Logins')
        $mockItem.Enabled = $true
        $mockServer.ServerAuditSpecifications.Add($mockItem)
    }

    Context 'When the caller supplies the specification' {
        It 'Should disable the specification only once' {
            $mockItem | Disable-SqlDscAuditSpecification -Force
            $mockItem | Disable-SqlDscAuditSpecification -Force

            $mockItem.DisableCount | Should-Be 1
            $mockItem.EnableCount | Should-Be 0
        }

        It 'Should skip the change with Force and WhatIf' {
            Disable-SqlDscAuditSpecification -AuditSpecificationObject $mockItem -Force -WhatIf

            $mockItem.DisableCount | Should-Be 0
        }

        It 'Should refresh a previously correct state before deciding to skip the change' {
            $mockItem.Enabled = $false
            Add-Member -InputObject $mockItem -MemberType ScriptMethod -Name Refresh -Force -Value {
                $this.Enabled = $true
            }

            $mockItem | Disable-SqlDscAuditSpecification -Force

            $mockItem.DisableCount | Should-Be 1
        }
    }

    Context 'When server collations differ' {
        It 'Should report a missing name and update the matching server' {
            $mockOther = [Microsoft.SqlServer.Management.Smo.Server]::new('Other')
            $mockOther.ServerAuditSpecifications.NameComparer = [System.StringComparer]::OrdinalIgnoreCase
            $mockMatch = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockOther, 'Logins')
            $mockMatch.Enabled = $true
            $mockOther.ServerAuditSpecifications.Add($mockMatch)

            $mockResult = @($mockServer, $mockOther | Disable-SqlDscAuditSpecification -Name 'logins' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0].FullyQualifiedErrorId | Should-BeLikeString 'DSDAS0004*'
            $mockItem.DisableCount | Should-Be 0
            $mockMatch.DisableCount | Should-Be 1
        }
    }

    Context 'When SQL Server reports an error' {
        It 'Should propagate a failed lookup without changing the specification' {
            $mockServer.ServerAuditSpecifications.MockRefreshException = 'Read failed'

            $null = { $mockServer | Disable-SqlDscAuditSpecification -Name 'Logins' -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Read failed*'

            $mockItem.DisableCount | Should-Be 0
        }

        It 'Should stop before the next specification with ErrorAction Stop' {
            $mockItem.MockDisableException = 'Write failed'
            $mockNext = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($mockServer, 'Other')
            $mockNext.Enabled = $true

            $null = { $mockItem, $mockNext | Disable-SqlDscAuditSpecification -Force -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage '*Write failed*'

            $mockNext.DisableCount | Should-Be 0
        }
    }
}
